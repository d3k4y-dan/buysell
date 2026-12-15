package com.buysell.api.config;

import com.buysell.api.user.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

/** Creates the first admin from ADMIN_EMAIL / ADMIN_PASSWORD. Never promotes an existing account. */
@Component
public class AdminSeeder implements ApplicationRunner {
    private final UserRepository users;
    private final PasswordEncoder passwords;
    private final String email;
    private final String password;

    public AdminSeeder(UserRepository users, PasswordEncoder passwords,
                       @Value("${app.admin-email}") String email,
                       @Value("${app.admin-password}") String password) {
        this.users = users;
        this.passwords = passwords;
        this.email = email.trim().toLowerCase();
        this.password = password;
    }

    @Override
    public void run(ApplicationArguments args) {
        if (email.isEmpty() || password.length() < 8 || users.existsByEmail(email)) return;
        User admin = new User();
        admin.setFullName("Administrator");
        admin.setEmail(email);
        admin.setPasswordHash(passwords.encode(password));
        admin.setPhone("00000000");
        admin.setRole(Role.ADMIN);
        users.save(admin);
    }
}
