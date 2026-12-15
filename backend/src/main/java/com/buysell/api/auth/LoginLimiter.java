package com.buysell.api.auth;

import com.buysell.api.common.ApiException;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

/** Allows 5 failed logins per email+IP in 15 minutes. In memory: use Redis if you run several instances. */
@Component
public class LoginLimiter {
    private record Window(int failures, Instant resetAt) {}

    private final Map<String, Window> windows = new ConcurrentHashMap<>();

    public void check(String key) {
        Window w = windows.get(key);
        if (w != null && w.failures() >= 5 && Instant.now().isBefore(w.resetAt())) {
            throw new ApiException(HttpStatus.TOO_MANY_REQUESTS, "Too many attempts. Try again in 15 minutes");
        }
    }

    public void failed(String key) {
        Instant now = Instant.now();
        windows.values().removeIf(w -> now.isAfter(w.resetAt()));
        windows.merge(key, new Window(1, now.plusSeconds(900)),
                (old, fresh) -> new Window(old.failures() + 1, old.resetAt()));
    }

    public void succeeded(String key) { windows.remove(key); }
}
