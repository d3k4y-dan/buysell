package com.buysell.api.auth;

import com.buysell.api.common.ApiException;
import com.buysell.api.user.*;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    public record RegisterRequest(
            @NotBlank @Size(max = 100) String fullName,
            @NotBlank @Email @Size(max = 255) String email,
            @NotBlank @Size(min = 8, max = 72) String password,
            @NotBlank @Pattern(regexp = "\\+?[0-9]{8,15}", message = "must be 8-15 digits") String phone,
            @Size(max = 80) String city) {}

    public record LoginRequest(@NotBlank String email, @NotBlank String password) {}

    public record AuthResponse(String token, UserDto user) {}

    private final UserRepository users;
    private final PasswordEncoder passwords;
    private final JwtService jwt;
    private final LoginLimiter limiter;

    public AuthController(UserRepository users, PasswordEncoder passwords, JwtService jwt, LoginLimiter limiter) {
        this.users = users;
        this.passwords = passwords;
        this.jwt = jwt;
        this.limiter = limiter;
    }

    @PostMapping("/register")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse register(@Valid @RequestBody RegisterRequest r) {
        String email = r.email().trim().toLowerCase();
        if (users.existsByEmail(email)) {
            throw new ApiException(HttpStatus.CONFLICT, "An account with this email already exists");
        }
        User u = new User();
        u.setFullName(r.fullName().trim());
        u.setEmail(email);
        u.setPasswordHash(passwords.encode(r.password()));
        u.setPhone(r.phone());
        u.setCity(r.city());
        users.save(u);
        return signIn(u);
    }

    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest r, HttpServletRequest request) {
        String email = r.email().trim().toLowerCase();
        String key = email + "|" + request.getRemoteAddr();
        limiter.check(key);
        User u = users.findByEmail(email)
                .filter(found -> passwords.matches(r.password(), found.getPasswordHash()))
                .orElseThrow(() -> {
                    limiter.failed(key);
                    return new ApiException(HttpStatus.UNAUTHORIZED, "Wrong email or password");
                });
        if (u.isBlocked()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "This account has been blocked");
        }
        limiter.succeeded(key);
        return signIn(u);
    }

    /** Starting a new session invalidates the token held by any other device. */
    private AuthResponse signIn(User u) {
        String sessionId = UUID.randomUUID().toString();
        users.setSessionId(u.getId(), sessionId);
        return new AuthResponse(jwt.issue(u, sessionId), UserDto.of(u));
    }
}
