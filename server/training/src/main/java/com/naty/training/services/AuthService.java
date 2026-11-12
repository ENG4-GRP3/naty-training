package com.naty.training.services;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

import com.naty.training.models.Security.AccountCredentials;
import com.naty.training.models.Security.Token;
import com.naty.training.repository.UsersRepository;
import com.naty.training.securityJwt.JwtTokenProvider;

@Service
public class AuthService {

    @Autowired
    AuthenticationManager authenticationManager;

    @Autowired
    private JwtTokenProvider tokenProvider;

    @Autowired
    private UsersRepository repository;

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
