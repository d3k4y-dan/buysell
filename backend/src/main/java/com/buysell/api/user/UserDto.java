package com.buysell.api.user;

import java.time.Instant;

public record UserDto(Long id, String fullName, String email, String phone, String city,
                      Role role, boolean blocked, Instant createdAt) {
    public static UserDto of(User u) {
        return new UserDto(u.getId(), u.getFullName(), u.getEmail(), u.getPhone(), u.getCity(),
                u.getRole(), u.isBlocked(), u.getCreatedAt());
    }
}
