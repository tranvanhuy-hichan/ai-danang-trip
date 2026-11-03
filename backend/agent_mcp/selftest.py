"""Kiểm tra nhanh MCP: tool chạy được và rào chắn chỉ-đọc hoạt động. `python -m agent_mcp.selftest`"""
from . import server as s


def check(name: str, cond: bool) -> None:
    print(("OK   " if cond else "FAIL ") + name)
    if not cond:
        raise SystemExit(1)


check("db_schema có view pois", "pois" in s.db_schema()["views"])
check("search_pois trả kết quả", s.search_pois(limit=3)["row_count"] > 0)
check("get_poi cau-rong", s.get_poi("cau-rong")["poi"]["slug"] == "cau-rong")
check("search_knowledge", s.search_knowledge("chùa")["row_count"] > 0)
check("estimate_travel", s.estimate_travel([{"lat": 16.06, "lng": 108.22}, {"lat": 16.0, "lng": 108.26}])["total_minutes"] > 0)
check("chặn DELETE", "error" in s.db_query("DELETE FROM pois"))
check("chặn nhiều câu lệnh", "error" in s.db_query("SELECT 1; SELECT 2"))
check("không đọc được bảng users", "error" in s.db_query("SELECT * FROM public.users"))
check("không ghi được (role chỉ đọc)", "error" in s._run("CREATE TABLE x(a int)"))
print("Tất cả đạt.")
