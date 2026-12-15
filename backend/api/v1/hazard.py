import logging

from fastapi import APIRouter, HTTPException

from services.hazard_service import hazard_service

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/volcanoes", tags=["hazard"])


@router.get("/{volcano_id}/hazard-zones")
async def get_hazard_zones(volcano_id: str):
    """Zona KRB (Kawasan Rawan Bencana) resmi untuk satu gunung.

    Sumber: Peta Kawasan Rawan Bencana Gunung Api (Area) — BIG Satu Peta/PVMBG,
    dibekukan sebagai snapshot di repositori. Gunung tanpa data mengembalikan
    `available: false` (bukan error), agar UI bisa menjelaskan apa adanya.
    """
    try:
        return hazard_service.get_zones(volcano_id)
    except Exception as exc:  # noqa: BLE001
        logger.error(f"Gagal membaca snapshot KRB untuk {volcano_id}: {exc}", exc_info=True)
        raise HTTPException(
            status_code=500,
            detail="Terjadi kesalahan internal saat membaca data zona KRB.",
        )
