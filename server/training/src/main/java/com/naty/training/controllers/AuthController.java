package com.naty.training.controllers;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AuthenticationServiceException;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.naty.training.models.Security.AccountCredentials;
import com.naty.training.models.Security.GoogleCredentialRequest;
import com.naty.training.models.Security.RefreshTokenRequest;
import com.naty.training.models.Security.Token;
import com.naty.training.services.AuthService;

@RestController
@RequestMapping("/auth")
public class AuthController {

    @Autowired
    private AuthService authService;

    @Value("${google.client-id:}")
    private String googleClientId;

    @SuppressWarnings("rawtypes")
    @PostMapping("/signin")
    public ResponseEntity signin(@RequestBody AccountCredentials data) {
        if (data == null || data.getUsername() == null || data.getUsername().isBlank() || data.getPassword() == null
                || data.getPassword().isBlank()) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body("Invalid client request!");
        }

        var token = authService.signin(data);

        if (token == null)
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body("Invalid cliente request");
        return token;
    }

    @PostMapping("/google")
    public ResponseEntity<?> signinWithGoogle(@RequestBody GoogleCredentialRequest data) {
        if (googleClientId == null || googleClientId.isBlank()) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body("Google authentication is not configured");
        }
        if (data == null || data.credential() == null || data.credential().isBlank()) {
            return ResponseEntity.badRequest().body("Invalid client request");
        }

        try {
            Token token = authService.signinWithGoogle(data.credential());
            return ResponseEntity.ok(token);
        } catch (BadCredentialsException e) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body("Google account is not authorized");
        } catch (AuthenticationServiceException e) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body("Google authentication is temporarily unavailable");
        }
    }

    @SuppressWarnings("rawtypes")
    @PostMapping("/refresh")
    public ResponseEntity refresh(@RequestBody RefreshTokenRequest data) {
        if (data == null || data.getRefreshToken() == null || data.getRefreshToken().isBlank()) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body("Invalid client request!");
        }

        return authService.refreshToken(data.getRefreshToken());
    }

}
