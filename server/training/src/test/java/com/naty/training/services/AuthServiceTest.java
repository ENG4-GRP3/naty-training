package com.naty.training.services;

import com.naty.training.models.Security.AccountCredentials;
import com.naty.training.repository.UsersRepository;
import com.naty.training.securityJwt.JwtTokenProvider;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

public class AuthServiceTest {

    @Mock
    AuthenticationManager authenticationManager;

    @Mock
    private JwtTokenProvider tokenProvider;

    @Mock
    private UsersRepository repository;

    @Autowired
    @InjectMocks
    private AuthService authService;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.initMocks(this);
    }

    @Test
    public void testAuthServiceNegative() {
        AuthService authService = new AuthService();

        AccountCredentials accountCredentials = new AccountCredentials();

        assertThrows(BadCredentialsException.class, () -> { authService.signin(accountCredentials); });
    }

    @Test
    public void testAuthServicePositive() {
        AccountCredentials accountCredentials = new AccountCredentials();
        accountCredentials.setUsername("testuser");
        accountCredentials.setPassword("testpassword");

        // Mock the authentication manager to authenticate the user correctly
        when(authenticationManager.authenticate(any())).thenReturn(null);

        assertThrows(BadCredentialsException.class, () -> { authService.signin(accountCredentials); });
    }


}
