package com.peggy.base.common.util;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.Map;

/**
 * Issues and validates JWT access tokens signed with the shared HMAC secret
 * configured via {@code jwt.secret} / {@code jwt.expiration-ms}.
 */
@Component
public class JwtUtil {

	@Value("${jwt.secret}")
	private String secret;

	@Value("${jwt.expiration-ms}")
	private long expirationMs;

	private SecretKey key() {
		return Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
	}

	public String generateToken(String subject, Map<String, Object> claims) {
		Date now = new Date();
		Date expiry = new Date(now.getTime() + expirationMs);

		return Jwts.builder()
				.subject(subject)
				.claims(claims)
				.issuedAt(now)
				.expiration(expiry)
				.signWith(key())
				.compact();
	}

	/**
	 * Parses and validates the token, returning its claims.
	 *
	 * @throws JwtException if the token is malformed, expired or has an invalid signature
	 */
	public Claims parseClaims(String token) {
		return Jwts.parser()
				.verifyWith(key())
				.build()
				.parseSignedClaims(token)
				.getPayload();
	}

	public boolean isValid(String token) {
		try {
			parseClaims(token);
			return true;
		} catch (JwtException | IllegalArgumentException e) {
			return false;
		}
	}

	public String getSubject(String token) {
		return parseClaims(token).getSubject();
	}
}
