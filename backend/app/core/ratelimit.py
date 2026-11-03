import time
from collections import defaultdict, deque

from .errors import AppError


class SlidingWindowLimiter:
    """Giới hạn số lần thử trong cửa sổ thời gian. LƯU TRONG BỘ NHỚ của 1 tiến trình:
    đủ cho dev/demo; khi chạy nhiều worker cần chuyển sang Redis."""

    def __init__(self, limit: int, window_seconds: int):
        self.limit, self.window = limit, window_seconds
        self._hits: dict[str, deque[float]] = defaultdict(deque)

    def check(self, key: str) -> None:
        now = time.monotonic()
        q = self._hits[key]
        while q and now - q[0] > self.window:
            q.popleft()
        if len(q) >= self.limit:
            raise AppError("too_many_attempts", "Too many attempts, try again later", 429)
        q.append(now)

    def reset(self, key: str) -> None:
        self._hits.pop(key, None)

    def clear(self) -> None:
        self._hits.clear()


login_limiter = SlidingWindowLimiter(limit=10, window_seconds=15 * 60)
