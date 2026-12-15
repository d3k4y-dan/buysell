package com.buysell.api.auth;

import com.buysell.api.user.User;
import java.time.Duration;
import java.time.Instant;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.stereotype.Service;

@Service
public class JwtService {
    private final JwtEncoder encoder;

    public JwtService(JwtEncoder encoder) { this.encoder = encoder; }

    public String issue(User user, String sessionId) {
        Instant now = Instant.now();
        var claims = JwtClaimsSet.builder()
                .subject(String.valueOf(user.getId()))
                .claim("sid", sessionId)
                .issuedAt(now)
                .expiresAt(now.plus(Duration.ofDays(7)))
                .build();
        var header = JwsHeader.with(MacAlgorithm.HS256).build();
        return encoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();
    }
}
