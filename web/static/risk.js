'use strict';

let riskReport = null;
const objective = $('#risk-objective');
const strategyLabels = {mitigar: 'Mitigar', evitar: 'Evitar', compartir: 'Compartir', aceptar_propuesto: 'Proponer aceptación'};
const roleLabels = {responsable: 'Responsable', encargado: 'Encargado', ambos: 'Responsable y encargado'};
const moduleLabels = {
  assets: 'Activos', processes: 'Procesos', 'evaluation-matrices': 'Matrices',
  'risk-evaluations': 'Evaluaciones de riesgo', documents: 'Documentos', audits: 'Auditorías',
  incidents: 'Incidentes', 'annex-a-controls': 'Catálogo de controles',
  'annex-a-assessments': 'Evaluaciones de controles', 'gap-requirements': 'Matriz de brecha',
};

function updateObjectiveCount() {
  $('#objective-count').textContent = `${objective.value.length.toLocaleString('es-PE')} / 4 000`;
}

function setObjective(value) {
  objective.value = value ?? '';
  updateObjectiveCount();
}

function setWorkflowStep(step) {
  document.querySelectorAll('.workflow-steps li').forEach(item => {
    if (item.id === `step-${step}`) item.setAttribute('aria-current', 'step');
    else item.removeAttribute('aria-current');
  });
}

objective.addEventListener('input', updateObjectiveCount);
updateObjectiveCount();
document.querySelectorAll('#risk-form [data-objective]').forEach(button => button.onclick = () => {
  setObjective(button.dataset.objective);
  objective.focus();
});

$('#risk-form').addEventListener('submit', async event => {
  event.preventDefault();
  if ($('#run-risk').disabled) return;
  if (!objective.value.trim()) {
    objective.setCustomValidity('Escribe un objetivo de evaluación.');
    objective.reportValidity();
    objective.setCustomValidity('');
    return;
  }
  evaluationInProgress = true;
  updateRunButton();
  setWorkflowStep('evaluation');
  $('#risk-error').hidden = true;
  $('#risk-result').hidden = true;
  $('#risk-trace-panel').hidden = false;
  $('#risk-trace-panel').open = true;
  renderTrace($('#risk-trace'), []);
  try {
    const result = await executeAgent({tarea: 'riesgos', objetivo: objective.value.trim()});
    $('#risk-trace-panel').open = false;
    setWorkflowStep('review');
    renderRiskResult(result, {focus: !$('#page-risk').hidden});
  } catch (error) {
    setWorkflowStep('objective');
    $('#run-status').textContent = 'Evaluación interrumpida.';
    $('#risk-error').textContent = error.message;
    $('#risk-error').hidden = false;
  } finally {
    evaluationInProgress = false;
    updateRunButton();
  }
});

function riskList(title, values) {
  return values?.length ? `<h4>${esc(title)}</h4><ul class="risk-list">${values.map(value => `<li>${esc(value)}</li>`).join('')}</ul>` : '';
}

function facts(pairs) {
  return `<dl class="facts">${pairs.map(([label, value]) => `<dt>${esc(label)}</dt><dd>${esc(value)}</dd>`).join('')}</dl>`;
}

function renderTracking(tracking, scope) {
  if (!tracking) return '';
  const years = Object.entries(tracking.fechas_verificacion_por_anio || {}).map(([year, count]) => `${year} (${count})`);
  const efficacy = Object.entries(tracking.eficacia_registrada || {})
    .map(([status, records]) => `${status.replaceAll('_', ' ')} (${records.length})`).join(', ');
  const rows = [
    ['Evaluaciones consultadas', tracking.registros_consultados],
    ['Sin fecha registrada', tracking.sin_fecha_registrada?.length ?? 0],
    ['Fecha no disponible', tracking.fecha_no_disponible?.length ?? 0],
    ['Fechas de verificación por año', years.join(', ') || 'Ninguna en la muestra'],
    ['Eficacia registrada', efficacy || 'Sin resultados disponibles'],
  ];
  const pending = [
    ...(tracking.sin_fecha_registrada || []).map(id => [id, 'Sin fecha registrada']),
    ...(tracking.fecha_no_disponible || []).map(id => [id, 'Fecha no disponible']),
  ];
  const fullQuery = scope.find(item => item.modulo === 'risk-evaluations' && !item.registro_id && !item.busqueda);
  return `<section class="result-section"><h3>Seguimiento de evaluaciones</h3>
    ${Number.isInteger(fullQuery?.total) ? `<p>GESTITEL informó ${esc(fullQuery.total)} registros en el módulo.</p>` : ''}
    <table class="tracking-stats"><tbody>${rows.map(([label, value]) =>
      `<tr><th scope="row">${esc(label)}</th><td>${esc(value)}</td></tr>`).join('')}</tbody></table>
    ${pending.length ? `<details class="scenario-details"><summary>Registros con fecha pendiente de comprobar</summary>${facts(pending)}</details>` : ''}
  </section>`;
}

function renderDeficiencies(items) {
  if (!items?.length) return '';
  return `<section class="result-section"><h3>Deficiencias recibidas</h3>
    ${items.map(item => `<article class="agent-reference"><div class="event-heading"><strong>${esc(item.id)}</strong>
      <span class="state-label">${item.vinculada_a_propuesta ? 'Vinculada a una propuesta' : 'Pendiente de vincular'}</span></div>
      <p>${esc(item.descripcion)}</p></article>`).join('')}
  </section>`;
}

function renderTechnicalAnalysis(analysis) {
  if (!analysis) return '';
  const observations = (analysis.hechos || []).map(fact =>
    `${fact.afirmacion} [${fact.referencias_ids.join(', ')}]`);
  return `<details class="scenario-details" open><summary>Análisis técnico</summary>
    ${facts([['Cadena causal', analysis.cadena_causal], ['Dimensiones afectadas', analysis.dimensiones_cid.join(', ')],
      ['Estado de los controles', analysis.estado_controles]])}
    ${riskList('Hechos y evidencia', observations)}
  </details>`;
}

function renderEstimate(estimate) {
  if (!estimate) return '<p>Evaluación pendiente de información.</p>';
  const rows = [];
  if (estimate.banda_aplicada) {
    const band = estimate.banda_aplicada;
    rows.push(['Banda aplicada', `${band.nivel} · ${band.minimo}–${band.maximo}`]);
  }
  for (const [axis, label, key] of [['P', 'Probabilidad', 'probabilidad'], ['I', 'Impacto', 'impacto']]) {
    const criterion = estimate.criterios_aplicados?.[axis];
    const detail = criterion ? [criterion.nombre, criterion.descripcion].filter(Boolean).join(' · ') : '';
    rows.push([label, detail ? `${estimate[key]} · ${detail}` : estimate[key]]);
    rows.push([`Justificación de ${label.toLowerCase()}`, estimate[`justificacion_${key}`]]);
  }
  return `<p><strong>Estimación propuesta</strong> · P=${esc(estimate.probabilidad)} × I=${esc(estimate.impacto)} = ${esc(estimate.puntaje)}</p>
    ${facts(rows)}`;
}

function renderScenario(risk) {
  const estimate = risk.evaluacion;
  const monitoring = risk.plan_monitoreo;
  const references = [...(risk.referencias || []), ...(risk.controles || [])];
  return `<article class="agent-conclusion">
    <div class="scenario-heading"><div><div class="asset-code">${esc(risk.activo)}</div><h3>${esc(risk.amenaza)}</h3></div>
      <span class="severity ${esc(estimate?.nivel?.toLowerCase())}">${estimate ?
        `${esc(estimate.nivel)} · ${esc(estimate.puntaje)} puntos` : 'Sin puntuación'}</span></div>
    <div class="scenario-columns">
      <div><h4>Escenario</h4><p><strong>Vulnerabilidad:</strong> ${esc(risk.vulnerabilidad)}</p>
        <p><strong>Consecuencia:</strong> ${esc(risk.consecuencia)}</p></div>
      <div><h4>Tratamiento propuesto</h4>
        ${facts([['Estrategia', strategyLabels[risk.estrategia] || risk.estrategia],
          ['Responsable', risk.responsable_propuesto], ['Plazo', risk.plazo_propuesto]])}</div>
    </div>
    ${renderTechnicalAnalysis(risk.analisis_tecnico)}
    ${riskList('Acciones', risk.acciones)}
    ${riskList('Directrices de tratamiento de datos', risk.directrices_tratamiento)}
    ${monitoring ? `<details class="scenario-details" open><summary>Plan de monitoreo</summary>
      ${facts([['Indicador', monitoring.indicador], ['Criterio de eficacia', monitoring.criterio_eficacia],
        ['Frecuencia o fecha', monitoring.frecuencia_o_fecha], ['Responsable', monitoring.responsable_propuesto]])}
      <p>Riesgo residual pendiente de verificar.</p></details>` : '<p>Riesgo residual pendiente de verificar.</p>'}
    <details class="scenario-details"><summary>Justificación y privacidad</summary>
      ${renderEstimate(estimate)}
      ${facts([['Rol de tratamiento', roleLabels[risk.rol_tratamiento] || 'Por determinar'],
        ['Impacto para las personas', risk.impacto_personas || 'Por determinar'],
        ['Evaluar EIPD', risk.requiere_eipd ? 'Sí' : 'No propuesto en esta revisión']])}
      ${riskList('Categorías de datos recuperadas', risk.datos_personales)}${riskList('Supuestos', risk.supuestos)}
    </details>
    <details class="scenario-details"><summary>Evidencia y referencias${references.length ? ` (${references.length})` : ''}</summary>
      ${riskList('Información faltante', risk.informacion_faltante)}${riskList('Evidencia a solicitar', risk.evidencia_a_solicitar)}
      ${references.map(renderReference).join('')}
    </details>
  </article>`;
}

function renderMatrix(method, criteria) {
  if (!method) return '<p>Sin matriz recuperada. La evaluación no asignó puntuaciones.</p>';
  return `<h3>Matriz de valoración</h3>
    ${facts([['Matriz', method.nombre], ['ID en GESTITEL', method.matriz_id || 'No registrado'],
      ['Versión', method.version], ['Escala', method.escala ? `1 a ${method.escala} por eje` : 'No registrada'],
      ['Cálculo', method.formula]])}
    ${[['P', 'Probabilidad'], ['I', 'Impacto']].map(([axis, label]) => criteria?.[axis]?.length ?
      `<h4>${label}</h4>${facts(criteria[axis].map(level => [
        [level.valor, level.nombre].filter(Boolean).join(' · '), level.descripcion || 'Sin descriptor informado',
      ]))}` : '').join('')}
    ${method.bandas?.length ? `<h4>Bandas de severidad</h4>${facts(method.bandas.map(band =>
      [band.nivel, `${band.minimo}–${band.maximo} puntos`]))}` : ''}`;
}

function renderMethodologySources(sources) {
  if (!sources?.length) return '';
  return `<h3>Fuentes metodológicas</h3>${sources.map(source => `<article class="agent-reference">
    <strong>${esc(source.nombre)}</strong>
    ${source.archivo ? `<small>${esc(source.archivo)}</small>` : ''}
    ${source.paginas_pdf?.length ? `<small>Páginas PDF ${esc(source.paginas_pdf.join(', '))}</small>` : ''}
    ${source.consultado_en ? `<small>Consulta ${esc(formatDate(source.consultado_en))}</small>` : ''}
    <p>${esc(source.uso)}</p>${sourceLink(source.url)}
  </article>`).join('')}`;
}

function renderScope(result) {
  const pages = (result.alcance || []).map(item => {
    const resource = moduleLabels[item.modulo] || item.modulo;
    const query = item.registro_id ? `registro ${item.registro_id}` : `página ${item.pagina}`;
    const count = Number.isInteger(item.registros_recuperados) ? ` · ${item.registros_recuperados} recuperados` : '';
    const search = item.busqueda ? ` · búsqueda solicitada: ${item.busqueda}` : '';
    return `${resource} · ${query}${count}${search} · ${formatDate(item.consultado_en)}`;
  });
  return `<details class="result-section scenario-details"><summary>Matriz, fuentes y alcance</summary>
    ${renderMatrix(result.metodologia, result.criterios_matriz)}
    ${renderMethodologySources(result.fuentes_metodologia)}
    ${riskList('Consultas a GESTITEL', pages)}${riskList('Limitaciones', result.limitaciones)}
  </details>`;
}

function renderRiskResult(result, {focus = false, publicationOpen = false} = {}) {
  riskReport = result;
  const panel = $('#risk-result');
  const risks = result.riesgos || [];
  const proposal = result.estado_respuesta === 'propuesta';
  const tracking = result.seguimiento_evaluaciones;
  const title = proposal ? 'Propuesta pendiente de revisión' :
    tracking ? 'Seguimiento de riesgos' : 'Evidencia insuficiente';
  const subtitle = proposal ? `${risks.length} ${risks.length === 1 ? 'escenario propuesto' : 'escenarios propuestos'}` :
    tracking ? 'La revisión de registros está disponible. Para proponer escenarios hace falta más evidencia.' :
      result.error_contexto || 'Consulta el alcance y la evidencia pendiente para continuar.';
  panel.innerHTML = `<div class="panel-heading"><div><h2 id="risk-result-title" class="result-heading" tabindex="-1">${title}</h2>
    <p>${esc(subtitle)}</p></div><div class="button-group">
    ${result.ejecucion_id ? `<a class="secondary-button" href="/api/risks/report/${encodeURIComponent(result.ejecucion_id)}">Descargar PDF</a>` : ''}
    <button type="button" class="secondary-button" id="risk-export">Exportar JSON</button></div></div>
    ${renderTracking(tracking, result.alcance || [])}
    ${renderDeficiencies(result.deficiencias)}
    ${risks.map(renderScenario).join('')}
    ${renderScope(result)}
    ${result.ejecucion_id ? renderRiskReview(result) + renderPublicationPanel(result, publicationOpen) : ''}`;
  panel.hidden = false;
  const reviewForm = $('#risk-review');
  if (reviewForm) reviewForm.onsubmit = submitRiskReview;
  setupPublication();
  $('#risk-export').onclick = () => download(
    new Blob([JSON.stringify(result, null, 2)], {type: 'application/json'}), 'GESTITEL-propuesta-riesgos.json');
  if (focus) {
    $('#risk-result-title').focus({preventScroll: true});
    panel.scrollIntoView({block: 'start'});
  }
}

function renderRiskReview(result) {
  const events = (result.revisiones || []).map(review => `<article class="agent-reference">
    <strong>${esc(review.reviewer)} · ${review.decision === 'revisado' ? 'Revisado' : 'Requiere cambios'}</strong>
    <small>${esc(formatDate(review.fecha))}</small><p>${esc(review.comment)}</p></article>`).join('');
  return `<section class="result-section"><h3 id="review-title" tabindex="-1">Revisión local</h3>${events}
    <form id="risk-review" class="review-form" aria-labelledby="review-title">
      <div class="form-grid">
        <div><label for="risk-reviewer">Nombre del revisor</label><input id="risk-reviewer" required minlength="3" maxlength="150"></div>
        <div><label for="risk-decision">Decisión</label><select id="risk-decision"><option value="revisado">Revisado</option><option value="requiere_cambios">Requiere cambios</option></select></div>
      </div>
      <div><label for="risk-comment">Observaciones</label><textarea id="risk-comment" required minlength="3" maxlength="1500" rows="3"></textarea></div>
      <div class="button-group"><button class="secondary-button" type="submit">Registrar revisión</button></div>
    </form></section>`;
}

async function submitRiskReview(event) {
  event.preventDefault();
  const button = event.currentTarget.querySelector('button');
  const run = riskReport.ejecucion_id;
  button.disabled = true;
  try {
    await api(`/api/history/${encodeURIComponent(run)}/review`, {
      revisor: $('#risk-reviewer').value, decision: $('#risk-decision').value, comentario: $('#risk-comment').value,
    });
    await reloadRisk(run);
    $('#review-title')?.focus();
    toast('Revisión registrada.');
  } catch (error) {
    toast(error.message);
  } finally {
    button.disabled = false;
  }
}

const publicationModes = {crear: 'Creación', actualizar: 'Actualización'};
const publicationStates = {
  sending: 'Envío en curso', uncertain: 'Envío por comprobar', published: 'Registrado', failed: 'Envío fallido',
};

function renderPublicationPanel(result, open) {
  if (result.estado_respuesta !== 'propuesta') return '';
  const events = (result.publicaciones || []).map(item => `<article class="agent-reference">
    <strong>${esc(publicationModes[item.mode] || item.mode)} · ${esc(publicationStates[item.state] || item.state)}</strong>
    ${item.result ? `<p>Riesgo ${esc(item.result.codigo || item.result.id)} · ${sourceLink(item.result.url)}</p>` : ''}
    ${item.error ? `<p>${esc(item.error)}</p>` : ''}
    ${['sending', 'uncertain'].includes(item.state) ?
      `<button type="button" class="secondary-button" data-reconcile="${esc(item.id)}">Comprobar en GESTITEL</button>` : ''}</article>`).join('');
  return `<details class="result-section publication"${open ? ' open' : ''}>
    <summary>Registrar en GESTITEL</summary>
    <p>Verifica los datos en la vista previa y confirma el envío para guardarlos en GESTITEL.</p>${events}
    <form id="publication-form">
      <div><label for="publication-risk">Escenario</label><select id="publication-risk">
        ${result.riesgos.map((risk, index) => `<option value="${index}">${esc(risk.activo)} · ${esc(risk.amenaza)}</option>`).join('')}
      </select></div>
      <div class="form-grid">
        <div><label for="publication-mode">Operación</label><select id="publication-mode">
          <option value="crear">Crear riesgo</option><option value="actualizar">Actualizar riesgo existente</option></select></div>
        <div id="publication-target-field" hidden><label for="publication-target">ID del riesgo existente</label>
          <input id="publication-target" type="number" min="1" step="1"></div>
      </div>
      <button class="secondary-button" type="submit">Preparar vista previa</button>
    </form>
    <p id="publication-error" class="error" role="alert" hidden></p>
    <div id="publication-preview" hidden></div>
  </details>`;
}

function setupPublication() {
  const form = $('#publication-form');
  if (!form) return;
  const run = riskReport.ejecucion_id;
  const previewPanel = $('#publication-preview');
  const errorNotice = $('#publication-error');
  form.oninput = () => {
    const update = $('#publication-mode').value === 'actualizar';
    $('#publication-target-field').hidden = !update;
    $('#publication-target').required = update;
    previewPanel.hidden = true;
    const pendingConfirmation = previewPanel.querySelector('button');
    if (pendingConfirmation) pendingConfirmation.disabled = true;
    errorNotice.hidden = true;
  };
  form.onsubmit = async event => {
    event.preventDefault();
    const controls = Array.from(form.elements);
    controls.forEach(control => control.disabled = true);
    errorNotice.hidden = true;
    previewPanel.hidden = true;
    try {
      const input = {indice: Number($('#publication-risk').value)};
      if ($('#publication-mode').value === 'actualizar') input.riesgo_remoto = Number($('#publication-target').value);
      const preview = await api(`/api/history/${encodeURIComponent(run)}/gestitel/preview`, input);
      if (previewPanel.isConnected && riskReport.ejecucion_id === run) showPublicationPreview(preview, run);
    } catch (error) {
      errorNotice.textContent = error.message;
      errorNotice.hidden = false;
    } finally {
      controls.forEach(control => control.disabled = false);
    }
  };
  document.querySelectorAll('[data-reconcile]').forEach(button => button.onclick = async () => {
    button.disabled = true;
    try {
      await api(`/api/gestitel/previews/${encodeURIComponent(button.dataset.reconcile)}/reconcile`, {});
      await reloadRisk(run, {publicationOpen: true});
    } catch (error) {
      toast(error.message);
    } finally {
      button.disabled = false;
    }
  });
}

function showPublicationPreview(preview, run) {
  const labels = {
    risk_owner: 'Propietario propuesto', threat: 'Amenaza', vulnerability: 'Vulnerabilidad',
    description: 'Consecuencia', controlled_probability: 'Probabilidad', controlled_impact: 'Impacto',
    response_strategy: 'Estrategia',
  };
  const strategies = {M: 'Mitigar', E: 'Evitar', T: 'Compartir o transferir'};
  const changes = Object.entries(labels).map(([key, label]) => {
    const previous = preview.actual?.[key];
    const proposed = preview.datos[key];
    const display = value => esc((key === 'response_strategy' ? strategies[value] || value : value) ?? 'Sin dato');
    return `<dt>${label}</dt><dd>${preview.actual ? `<span class="previous-value">Actual: ${display(previous)}.</span> Propuesto: ` : ''}${display(proposed)}</dd>`;
  }).join('');
  const panel = $('#publication-preview');
  panel.innerHTML = `<h4 id="preview-title" tabindex="-1">${preview.accion === 'crear' ? 'Vista previa de creación' :
    `Vista previa del riesgo ${esc(preview.riesgo_remoto)}`}</h4>
    <dl class="facts">${changes}</dl><p>${esc(preview.aviso)}</p>
    <details class="scenario-details"><summary>Ver datos del envío</summary><pre>${esc(JSON.stringify(preview.datos, null, 2))}</pre></details>
    <form id="publication-confirm">
      <div><label for="publication-reviewer">Nombre de quien autoriza</label><input id="publication-reviewer" minlength="3" maxlength="150" required></div>
      <label class="confirmation"><input id="publication-approved" type="checkbox" required> Apruebo estos datos y autorizo guardarlos en GESTITEL.</label>
      <button class="primary-button" type="submit">Confirmar envío a GESTITEL</button>
    </form>`;
  panel.hidden = false;
  $('#preview-title').focus();
  $('#publication-confirm').onsubmit = async event => {
    event.preventDefault();
    if (panel.hidden || riskReport.ejecucion_id !== run) return;
    const button = event.currentTarget.querySelector('button');
    button.disabled = true;
    try {
      const result = await api(`/api/gestitel/previews/${encodeURIComponent(preview.id)}/confirm`, {
        revisor: $('#publication-reviewer').value, huella: preview.huella, confirmar: $('#publication-approved').checked,
      });
      toast(`Guardado en GESTITEL: ${result.codigo || result.id}`);
    } catch (error) {
      toast(error.message);
    }
    try {
      await reloadRisk(run, {publicationOpen: true});
    } catch {
      toast('No se pudo actualizar el historial. Vuelve a abrir esta evaluación para comprobar el estado.');
    }
  };
}

async function reloadRisk(run, options) {
  const entry = await api(`/api/history/${encodeURIComponent(run)}`);
  if (riskReport.ejecucion_id === run && !evaluationInProgress) {
    renderRiskResult({...entry.resultado, ejecucion_id: entry.id, revisiones: entry.revisiones,
      publicaciones: entry.publicaciones}, options);
    if (options?.publicationOpen) $('.publication > summary')?.focus();
  }
}
