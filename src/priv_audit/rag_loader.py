"""Corpus de ISO/IEC 27701:2025 con procedencia y diagnóstico de extracción."""
import hashlib
import json
import re
from functools import lru_cache
from pathlib import Path
from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[2]
CHUNK_SIZE = 800
CHUNK_OVERLAP = 150
ORIGINAL_NORMATIVE_SOURCE = 'ISO 27701-2025.pdf'
RISK_NORMATIVE_SOURCE = 'ISO-IEC-27701-2025-OCR.pdf'


def limpiar_texto(texto):
    return re.sub(r'\s+', ' ', texto.replace('\x00', '')).strip()


def chunk_texto(texto, fuente):
    return [{'texto': texto[start:start + CHUNK_SIZE].strip(), 'fuente': fuente}
            for start in range(0, len(texto), CHUNK_SIZE - CHUNK_OVERLAP)
            if texto[start:start + CHUNK_SIZE].strip()]


def cargar_pdf(ruta):
    path = Path(ruta)
    chunks = []
    for number, page in enumerate(PdfReader(path).pages, 1):
        for chunk in chunk_texto(limpiar_texto(page.extract_text() or ''), path.name):
            chunks.append(dict(chunk, pagina=number))
    return chunks


def archivos_corpus():
    sources = [ROOT / 'ISOS' / name for name in (ORIGINAL_NORMATIVE_SOURCE, RISK_NORMATIVE_SOURCE)]
    return [path for path in sources if path.is_file()]


def _signature():
    paths = archivos_corpus() + [ROOT / 'ISOS/fuentes.json']
    return tuple((str(p), p.stat().st_mtime_ns, p.stat().st_size) for p in paths if p.exists())


@lru_cache(maxsize=1)
def _load(signature):
    manifest_path = ROOT / 'ISOS/fuentes.json'
    manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {}
    chunks, documents = [], []
    for path in archivos_corpus():
        error = None
        info = manifest.get(path.name, {})
        if path.name == ORIGINAL_NORMATIVE_SOURCE:
            extracted = []
            error = 'Original conservado. Texto consultable en ' + RISK_NORMATIVE_SOURCE
        else:
            try:
                extracted = cargar_pdf(path)
                if extracted:
                    error = 'Texto OCR: verificar citas y tablas contra la imagen original.'
            except Exception:
                extracted, error = [], 'No se pudo extraer texto de este archivo.'
        url = info.get('url')
        kind = info.get('tipo_fuente', 'sin_verificar')
        for index, chunk in enumerate(extracted):
            identity = f"{path.name}:{chunk.get('pagina', 0)}:{index}:{chunk['texto']}"
            chunk.update(id=hashlib.sha256(identity.encode()).hexdigest()[:16], url=url, tipo_fuente=kind)
        chunks.extend(extracted)
        documents.append(dict(nombre=path.name, tipo=path.suffix[1:].upper(), bytes=path.stat().st_size,
                              fragmentos=len(extracted), indexado=bool(extracted), url=url,
                              tipo_fuente=kind, sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                              aviso=error or (None if extracted else 'Sin texto extraíble; necesita OCR o una copia con texto.')))
    return chunks, documents


def cargar_base_conocimiento():
    return _load(_signature())[0]


def diagnostico_documentos():
    return _load(_signature())[1]


@lru_cache(maxsize=1)
def _retriever(signature, sources=None):
    from .rag_retriever import Retriever
    chunks = _load(signature)[0]
    if sources is not None:
        chunks = [c for c in chunks if c['fuente'] in sources]
    return Retriever(chunks)


def obtener_retriever(sources=None):
    return _retriever(_signature(), tuple(sorted(sources)) if sources is not None else None)
