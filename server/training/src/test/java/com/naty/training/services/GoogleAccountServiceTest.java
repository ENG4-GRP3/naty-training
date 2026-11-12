package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.security.crypto.password.PasswordEncoder;

import com.naty.training.models.Permission;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.PermissionRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

class GoogleAccountServiceTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private UsersRepository usersRepository;

    @Mock
    private PermissionRepository permissionRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    private GoogleAccountService service;

    @BeforeEach
    void setUp() {
        MockitoAnnotations.openMocks(this);
        service = new GoogleAccountService(
                userRepository,
                usersRepository,
                permissionRepository,
                passwordEncoder);
    }

    @Test
    void createsActiveUserAccountWithDefaultRoleAndGoogleSubject() {
        Permission userRole = new Permission();
        userRole.setDescription("COMMMON_USER");

        when(usersRepository.findByGoogleSubject("google-sub")).thenReturn(null);
        when(usersRepository.findByPersonEmail("person@example.com")).thenReturn(List.of());
        when(usersRepository.existsByUserName("person@example.com")).thenReturn(false);
        when(permissionRepository.findByDescription("COMMMON_USER")).thenReturn(userRole);
        when(userRepository.save(any(User.class))).thenAnswer(invocation -> {
            User person = invocation.getArgument(0);
            person.setId(UUID.randomUUID());
            return person;
        });
        when(passwordEncoder.encode(any(String.class))).thenReturn("encoded-random-password");
        when(usersRepository.save(any(Users.class))).thenAnswer(invocation -> invocation.getArgument(0));

        Users account = service.findOrCreate(
                "person@example.com",
                "Example Person",
                "google-sub");

        assertEquals("person@example.com", account.getUsername());
        assertEquals("google-sub", account.getGoogleSubject());
        assertEquals("encoded-random-password", account.getPassword());
        assertTrue(account.isEnabled());
        assertEquals("COMMMON_USER", account.getRoles().get(0));
        assertNotNull(account.getId_person());
        verify(usersRepository).save(account);
    }
}
