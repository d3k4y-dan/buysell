package com.buysell.api.user;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/me")
public class MeController {
    public record ProfileRequest(
            @NotBlank @Size(max = 100) String fullName,
            @NotBlank @Pattern(regexp = "\\+?[0-9]{8,15}", message = "must be 8-15 digits") String phone,
            @Size(max = 80) String city) {}

    private final CurrentUser current;
    private final UserRepository users;

    public MeController(CurrentUser current, UserRepository users) {
        this.current = current;
        this.users = users;
    }

    @DeleteMapping("/session")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void signOut() { users.setSessionId(current.id(), null); }

    @GetMapping
    public UserDto me() { return UserDto.of(current.get()); }

    @PutMapping
    @Transactional
    public UserDto update(@Valid @RequestBody ProfileRequest r) {
        User u = current.get();
        u.setFullName(r.fullName().trim());
        u.setPhone(r.phone());
        u.setCity(r.city());
        return UserDto.of(u);
    }
}
