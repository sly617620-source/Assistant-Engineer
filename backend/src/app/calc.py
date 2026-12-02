"""الحاسبات الهندسية (نظام متري). نتائج استرشادية."""
from pydantic import BaseModel, Field, ConfigDict

class _In(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

class Area(_In):
    length_m: float = Field(gt=0, le=10000); width_m: float = Field(gt=0, le=10000)
class Slope(_In):
    rise_m: float = Field(ge=0, le=1000); run_m: float = Field(gt=0, le=10000)
class Units(_In):
    value: float; from_unit: str = Field(pattern="^(mm|cm|m|in|ft)$"); to_unit: str = Field(pattern="^(mm|cm|m|in|ft)$")
class Finishes(_In):
    area_m2: float = Field(gt=0, le=1e6); coverage_m2_per_unit: float = Field(gt=0)
    coats: int = Field(default=1, ge=1, le=10); waste_percent: float = Field(default=10, ge=0, le=50)
class Load(_In):
    area_m2: float = Field(gt=0, le=1e5); dead_kn_m2: float = Field(ge=0, le=100); live_kn_m2: float = Field(ge=0, le=100)

_MM = {"mm": 1, "cm": 10, "m": 1000, "in": 25.4, "ft": 304.8}
LOAD_WARNING = "تقدير أولي (أحمال خدمة دون معاملات تصعيد). ليس بديلًا عن التصميم الإنشائي المعتمد."

def area(i: Area): return {"area_m2": round(i.length_m * i.width_m, 3)}
def slope(i: Slope):
    import math
    return {"percent": round(i.rise_m / i.run_m * 100, 2), "degrees": round(math.degrees(math.atan2(i.rise_m, i.run_m)), 2),
            "ratio": None if i.rise_m == 0 else f"1:{round(i.run_m / i.rise_m, 2)}"}
def units(i: Units): return {"value": round(i.value * _MM[i.from_unit] / _MM[i.to_unit], 6), "unit": i.to_unit}
def finishes(i: Finishes):
    import math
    exact = i.area_m2 * i.coats / i.coverage_m2_per_unit * (1 + i.waste_percent / 100)
    return {"exact_units": round(exact, 3), "units_to_buy": math.ceil(exact - 1e-9)}
def load(i: Load): return {"total_kn": round(i.area_m2 * (i.dead_kn_m2 + i.live_kn_m2), 3), "warning": LOAD_WARNING}

CALCULATORS = {
    "area": ("حاسبة المساحات", Area, area), "slope": ("الميل والانحدار", Slope, slope),
    "units": ("تحويل الوحدات", Units, units), "finishes": ("كميات التشطيب", Finishes, finishes),
    "load": ("أحمال تقريبية", Load, load)}
