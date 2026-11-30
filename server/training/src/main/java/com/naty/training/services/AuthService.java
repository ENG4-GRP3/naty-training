package com.naty.training.services;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AuthenticationServiceException;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

import com.google.api.client.googleapis.auth.oauth2.GoogleIdToken;
import com.google.api.client.googleapis.auth.oauth2.GoogleIdTokenVerifier;
import com.naty.training.models.Security.AccountCredentials;
import com.naty.training.models.Security.Token;
import com.naty.training.repository.UsersRepository;
import com.naty.training.securityJwt.JwtTokenProvider;

import java.io.IOException;
import java.security.GeneralSecurityException;
import java.util.Locale;

@Service
public class AuthService {

    @Autowired
    AuthenticationManager authenticationManager;

    @Autowired
    private JwtTokenProvider tokenProvider;

    @Autowired
    private UsersRepository repository;

    @Autowired
    private GoogleIdTokenVerifier googleIdTokenVerifier;

    @Autowired
    private GoogleAccountService googleAccountService;

    @Value("${google.client-id:}")
    private String googleClientId;

    @SuppressWarnings("rawtypes")
    public ResponseEntity signin(AccountCredentials data) {
        try {
            var username = data.getUsername();
            var password = data.getPassword();
            authenticationManager.authenticate(new UsernamePasswordAuthenticationToken(username, password));

            var user = repository.findByUsername(username);

            var tokenReponse = new Token();

            if (user != null) {
                tokenReponse = tokenProvider.createAccessToken(username, user.getRoles());
            } else {
                throw new UsernameNotFoundException("Username " + username + " not found!!");
            }

            return ResponseEntity.ok(tokenReponse);

        } catch (Exception e) {
            throw new BadCredentialsException("Username or password as invalid!");
        }
    }

    public Token signinWithGoogle(String credential) {
        if (googleClientId == null || googleClientId.isBlank()) {
            throw new IllegalStateException("Google authentication is not configured");
        }

        GoogleIdToken idToken;
        try {
            idToken = googleIdTokenVerifier.verify(credential);
        } catch (GeneralSecurityException | IOException e) {
            throw new AuthenticationServiceException("Unable to verify Google ID token", e);
        }

        if (idToken == null) {
            throw new BadCredentialsException("Invalid Google ID token");
        }

        GoogleIdToken.Payload payload = idToken.getPayload();
        String email = payload.getEmail();
        String subject = payload.getSubject();
        Object nameClaim = payload.get("name");
        String name = nameClaim instanceof String value ? value.trim() : "";

        if (!Boolean.TRUE.equals(payload.getEmailVerified())
                || email == null
                || email.isBlank()
                || subject == null
                || subject.isBlank()) {
            throw new BadCredentialsException("Google account does not have verified identity claims");
        }

        email = email.trim().toLowerCase(Locale.ROOT);
        int separator = email.indexOf('@');
        if (separator <= 0 || separator == email.length() - 1) {
            throw new BadCredentialsException("Google account has an invalid email");
        }
        if (name.isBlank()) {
            name = email.substring(0, separator);
        }
        if (name.length() > 100) {
            name = name.substring(0, 100);
        }

        var user = googleAccountService.findOrCreate(email, name, subject);
        if (!Boolean.TRUE.equals(user.getEnabled())
                || !Boolean.TRUE.equals(user.getAccountNonExpired())
                || !Boolean.TRUE.equals(user.getAccountNonLocked())
                || !Boolean.TRUE.equals(user.getCredentialsNonExpired())
                || user.getPermissions() == null
                || user.getPermissions().isEmpty()) {
            throw new BadCredentialsException("User account is inactive");
        }

        return tokenProvider.createAccessToken(user.getUsername(), user.getRoles());
    }

    /**
     * Issues a fresh access/refresh token pair from a valid (non-expired) refresh token.
     * Roles are reloaded from the database so permission changes take effect on renewal.
     */
    @SuppressWarnings("rawtypes")
    public ResponseEntity refreshToken(String refreshToken) {
        if (refreshToken == null || refreshToken.isBlank()) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body("Invalid client request!");
        }

        try {
            var username = tokenProvider.getUsernameFromRefreshToken(refreshToken);
            var user = repository.findByUsername(username);

            if (user == null) {
                throw new UsernameNotFoundException("Username " + username + " not found!!");
            }

            var tokenResponse = tokenProvider.createAccessToken(username, user.getRoles());
            return ResponseEntity.ok(tokenResponse);
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body("Invalid or expired refresh token!");
        }
    }

}
