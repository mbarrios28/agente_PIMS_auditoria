'use strict';

const $ = selector => document.querySelector(selector);
const esc = value => String(value ?? '').replace(/[&<>"']/g, char => ({
  '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
}[char]));
const statusLabels = {
  completado: 'Completada', pendiente: 'Pendiente', ejecutando: 'En curso',
  error: 'Con error', rechazado: 'Rechazado', esperando: 'En espera', respaldo: 'Respaldo',
};
const toolLabels = {
  iniciar: 'Inicio', cargar_skill: 'Criterios de evaluación',
  preparar_contexto_riesgos: 'Preparación del contexto', buscar_documentos: 'Búsqueda normativa',
  consultar_contexto_riesgos: 'Consulta a GESTITEL', calcular_riesgo: 'Estimación del riesgo',
  finalizar_riesgos: 'Resultado de la evaluación', proveedor: 'Proveedor de IA', cuota_groq: 'Cuota de Groq',
};
let toastTimer;
let agentConfigured = false;
let evaluationInProgress = false;

function toast(message) {
  $('#toast').hidden = false;
  $('#toast').textContent = message;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => $('#toast').hidden = true, 6000);
}

async function api(path, data) {
  const options = data === undefined ? {} : {
    method: 'POST',
    headers: {'Content-Type': 'application/json'},
    body: JSON.stringify(data),
  };
  const response = await fetch(path, options);
  if (!response.headers.get('content-type')?.includes('application/json')) {
    throw new Error('El servidor devolvió una respuesta inesperada.');
  }
  const result = await response.json();
  if (!response.ok) throw new Error(result.error || 'No se pudo completar la solicitud.');
  return result;
}

function formatDate(value) {
  const date = new Date(value || '');
  return Number.isNaN(date.getTime()) ? 'Fecha no disponible' :
    date.toLocaleString('es-PE', {dateStyle: 'medium', timeStyle: 'short'});
}

function navigate(page, {focus = true} = {}) {
  const target = $(`#page-${page}`);
  document.querySelectorAll('.page').forEach(element => element.hidden = element !== target);
  document.querySelectorAll('.nav-item').forEach(button => {
    const active = button.dataset.page === page;
    button.classList.toggle('active', active);
    if (active) button.setAttribute('aria-current', 'page');
    else button.removeAttribute('aria-current');
  });
  $('#breadcrumb').textContent = page === 'risk' ? 'Evaluación' : 'Historial';
  if (focus) target.querySelector('h1').focus();
  if (page === 'history') renderHistory();
}

document.querySelectorAll('.nav-item').forEach(button =>
  button.addEventListener('click', () => navigate(button.dataset.page)));

function download(blob, name) {
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement('a');
  anchor.href = url;
  anchor.download = name;
  anchor.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

function sourceLink(url) {
  if (!url) return '';
  try {
    const parsed = new URL(url);
    return parsed.protocol === 'https:'
      ? `<a href="${esc(parsed.href)}" target="_blank" rel="noopener noreferrer">Abrir fuente</a>` : '';
  } catch {
    return '';
  }
}

function renderReference(ref) {
  const sourceNotes = {
    norma_aportada_ocr: 'Texto OCR. Contrasta el fragmento con el original.',
    metadatos_documentales: 'Ficha documental. Consulta el adjunto para verificar su contenido.',
    deficiencia_reportada: 'Deficiencia recibida para corroboración.',
  };
  const note = sourceNotes[ref.tipo_fuente];
  return `<article class="agent-reference">
    <strong>${esc(ref.fuente)}${ref.pagina ? ` · Página PDF ${esc(ref.pagina)}` : ''}</strong>
    ${ref.fragmento_id ? `<small>Referencia ${esc(ref.fragmento_id)}</small>` : ''}
    ${note ? `<small>${note}</small>` : ''}
    <blockquote>${esc(ref.cita)}</blockquote>${sourceLink(ref.url)}
  </article>`;
}

function renderTrace(target, events) {
  target.innerHTML = events.map(event => `<article class="agent-event ${esc(event.estado)}">
    <div class="event-heading"><strong>${esc(toolLabels[event.herramienta] || event.herramienta)}</strong>
      <span class="state-label">${esc(statusLabels[event.estado] || event.estado)} · ${Number(event.segundos || 0).toFixed(1)} s</span></div>
    ${event.motivo ? `<p>${esc(event.motivo)}</p>` : ''}
    ${event.resultado ? `<p>${esc(event.resultado)}</p>` : ''}
  </article>`).join('');
  if (target.id === 'risk-trace') {
    $('#trace-count').textContent = events.length ? `${events.length} ${events.length === 1 ? 'evento' : 'eventos'}` : '';
  }
}

async function executeAgent(payload) {
  const target = $('#risk-trace');
  const status = $('#run-status');
  status.textContent = 'Iniciando evaluación…';
  const run = await api('/api/agent/runs', payload);
  let eventCount = 0;
  while (true) {
    const result = await api(`/api/agent/runs/${encodeURIComponent(run.id)}`);
    const events = result.traza || [];
    if (events.length !== eventCount) {
      renderTrace(target, events);
      eventCount = events.length;
    }
    if (result.estado === 'completado') {
      status.textContent = 'Evaluación terminada. El resultado está disponible.';
      return {...result.resultado, ejecucion_id: run.id};
    }
    if (result.estado === 'error') throw new Error(result.error || 'La evaluación terminó con un error.');
    const latest = events.at(-1);
    const message = latest ?
      `${toolLabels[latest.herramienta] || latest.herramienta}: ${statusLabels[latest.estado] || latest.estado}.` :
      'Esperando el inicio del agente…';
    if (status.textContent !== message) status.textContent = message;
    await new Promise(resolve => setTimeout(resolve, 1200));
  }
}

async function renderHistory(offset = 0) {
  const target = $('#history-list');
  target.setAttribute('aria-busy', 'true');
  target.innerHTML = '<p class="muted" role="status">Cargando historial…</p>';
  try {
    const page = await api(`/api/history?limit=50&offset=${offset}`);
    if (!page.items.length) {
      target.innerHTML = `<section class="panel empty-state"><h2>Aún no hay evaluaciones guardadas</h2>
        <p>Prepara una evaluación para consultar aquí su resultado y las revisiones.</p>
        <button class="secondary-button" id="history-start" type="button">Ir a evaluación</button></section>`;
      $('#history-start').onclick = () => navigate('risk');
      return;
    }
    target.innerHTML = `<div class="panel history-list">${page.items.map(item => `<article class="history-entry">
      <div><div class="history-meta"><span class="state-label" data-state="${esc(item.estado)}">${esc(statusLabels[item.estado] || item.estado)}</span>
        <time datetime="${esc(item.fecha)}">${esc(formatDate(item.fecha))}</time></div>
        <h2>${esc(item.objetivo)}</h2></div>
      <button type="button" class="secondary-button" data-history-id="${esc(item.id)}">${item.estado === 'error' ? 'Ver detalle' : 'Abrir evaluación'}</button>
    </article>`).join('')}</div>
    <div class="history-footer"><p>${esc(page.total)} ${page.total === 1 ? 'evaluación' : 'evaluaciones'}</p>
      ${page.total > 50 ? `<div class="button-group"><button type="button" class="secondary-button" id="history-prev" ${offset === 0 ? 'disabled' : ''}>Anterior</button>
      <button type="button" class="secondary-button" id="history-next" ${offset + 50 >= page.total ? 'disabled' : ''}>Siguiente</button></div>` : ''}
    </div><section id="history-detail" class="panel" tabindex="-1" hidden></section>`;
    if ($('#history-prev')) $('#history-prev').onclick = () => renderHistory(Math.max(0, offset - 50));
    if ($('#history-next')) $('#history-next').onclick = () => renderHistory(offset + 50);
    target.querySelectorAll('[data-history-id]').forEach(button => button.onclick = () => openHistoryEntry(button));
  } catch (error) {
    target.innerHTML = '<p class="error" role="alert"></p><button class="secondary-button" id="history-retry" type="button">Reintentar</button>';
    target.querySelector('.error').textContent = error.message;
    $('#history-retry').onclick = () => renderHistory(offset);
  } finally {
    target.removeAttribute('aria-busy');
  }
}

async function openHistoryEntry(button) {
  button.disabled = true;
  try {
    const entry = await api(`/api/history/${encodeURIComponent(button.dataset.historyId)}`);
    if (entry.estado === 'completado') {
      if (evaluationInProgress) {
        toast('Espera a que termine la evaluación en curso antes de abrir otra.');
        return;
      }
      navigate('risk', {focus: false});
      setObjective(entry.objetivo);
      $('#risk-error').hidden = true;
      $('#risk-trace-panel').hidden = false;
      $('#risk-trace-panel').open = false;
      $('#run-status').textContent = 'Actividad de la evaluación guardada.';
      renderTrace($('#risk-trace'), entry.resultado.traza || []);
      setWorkflowStep('review');
      renderRiskResult({...entry.resultado, ejecucion_id: entry.id, revisiones: entry.revisiones,
        publicaciones: entry.publicaciones}, {focus: true});
    } else {
      const detail = $('#history-detail');
      detail.innerHTML = `<h2>${esc(entry.objetivo)}</h2><p class="error">${esc(entry.resultado?.error || 'El resultado aún no está disponible.')}</p>
        <div id="history-error-trace"></div>`;
      detail.hidden = false;
      renderTrace($('#history-error-trace'), entry.resultado?.traza || []);
      detail.focus();
    }
  } catch (error) {
    toast(error.message);
  } finally {
    button.disabled = false;
  }
}

function updateRunButton() {
  const button = $('#run-risk');
  button.disabled = !agentConfigured || evaluationInProgress;
  button.setAttribute('aria-busy', String(evaluationInProgress));
  button.textContent = evaluationInProgress ? 'Preparando evaluación…' : 'Preparar evaluación';
}

async function init() {
  const connection = $('#connection');
  const indicator = connection.closest('.connection-status');
  try {
    const status = await api('/api/status?detalle=0');
    agentConfigured = status.ai_ready && status.gestitel_ready;
    indicator.dataset.state = agentConfigured ? 'ready' : 'missing';
    if (status.ai_provider === 'codex') {
      $('#ai-data-notice').textContent = 'Codex recibe el objetivo y los registros seleccionados mediante la sesión de ChatGPT de este equipo. Las propuestas se guardan en el historial local.';
    } else if (status.ai_provider === 'antigravity') {
      $('#ai-data-notice').textContent = 'Antigravity recibe el objetivo y los registros seleccionados mediante la sesión local de agy en este equipo. Las propuestas se guardan en el historial local.';
    } else if (status.ai_provider === 'groq') {
      $('#ai-data-notice').textContent = 'Groq recibe el objetivo y los registros seleccionados, y Gemini los recibe si se activa el respaldo. Las propuestas se guardan en el historial local.';
    }
    if (agentConfigured) {
      if (status.ai_provider === 'codex') {
        connection.textContent = `Codex · ${status.modelo}`;
      } else if (status.ai_provider === 'antigravity') {
        connection.textContent = `Antigravity · ${status.modelo}`;
      } else {
        connection.textContent = 'Agente configurado';
      }
    } else {
      connection.textContent = status.ai_issue || (status.ai_ready ? 'Falta configurar GESTITEL' : 'Falta configurar IA');
    }
  } catch (error) {
    indicator.dataset.state = 'error';
    connection.textContent = 'Servidor no disponible';
    toast(error.message);
  } finally {
    updateRunButton();
  }
}

init();
