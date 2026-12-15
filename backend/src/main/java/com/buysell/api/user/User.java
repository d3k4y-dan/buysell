package com.buysell.api.user;

import jakarta.persistence.*;
import java.time.Instant;
import org.hibernate.annotations.DynamicUpdate;

@Entity
@DynamicUpdate // a profile edit must never write back an old session id
@Table(name = "users")
public class User {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String fullName;
    private String email;
    private String passwordHash;
    private String phone;
    private String city;
    @Enumerated(EnumType.STRING)
    private Role role = Role.USER;
    private boolean blocked;
    @Column(updatable = false) // changed only by UserRepository.setSessionId
    private String sessionId;
    @Column(updatable = false)
    private Instant createdAt = Instant.now();

    public Long getId() { return id; }
    public String getFullName() { return fullName; }
    public void setFullName(String v) { fullName = v; }
    public String getEmail() { return email; }
    public void setEmail(String v) { email = v; }
    public String getPasswordHash() { return passwordHash; }
    public void setPasswordHash(String v) { passwordHash = v; }
    public String getPhone() { return phone; }
    public void setPhone(String v) { phone = v; }
    public String getCity() { return city; }
    public void setCity(String v) { city = v; }
    public Role getRole() { return role; }
    public void setRole(Role v) { role = v; }
    public boolean isBlocked() { return blocked; }
    public void setBlocked(boolean v) { blocked = v; }
    public String getSessionId() { return sessionId; }
    public void setSessionId(String v) { sessionId = v; }
    public Instant getCreatedAt() { return createdAt; }
}
