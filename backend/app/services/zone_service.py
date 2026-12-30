from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import Region, Zone
from app.schemas.zone import WeatherSummaryOut, ZoneWeatherOut


def get_weather_summary(db: Session) -> WeatherSummaryOut:
    region = db.scalar(select(Region).where(Region.code == "ABJ"))
    zones = db.scalars(select(Zone).order_by(Zone.name.asc())).all()

    green_count = sum(1 for z in zones if z.current_weather == "GREEN")
    orange_count = sum(1 for z in zones if z.current_weather == "ORANGE")
    red_count = sum(1 for z in zones if z.current_weather == "RED")
    total_nodes = sum(z.total_nodes for z in zones)
    online_nodes = sum(z.online_nodes for z in zones)
    online_ratio = round((online_nodes / max(total_nodes, 1)) * 100.0, 1)

    return WeatherSummaryOut(
        region_name=region.name if region else "Abidjan et environs",
        total_zones=len(zones),
        green_count=green_count,
        orange_count=orange_count,
        red_count=red_count,
        total_nodes=total_nodes,
        online_nodes=online_nodes,
        online_ratio_pct=online_ratio,
        zones=[ZoneWeatherOut.model_validate(z) for z in zones],
    )


def get_zone_by_slug(db: Session, slug: str) -> Zone | None:
    return db.scalar(select(Zone).where(Zone.slug == slug))
