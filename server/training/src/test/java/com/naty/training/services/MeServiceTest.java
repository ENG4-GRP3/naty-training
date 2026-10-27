package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.security.crypto.password.PasswordEncoder;

import com.naty.training.dto.ChangePasswordRequest;
import com.naty.training.dto.MeResponse;
import com.naty.training.dto.UpdateMeRequest;
import com.naty.training.exception.BusinessException;
import com.naty.training.models.Permission;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

public class MeServiceTest {

    @Mock
    private CurrentUserService currentUser;

    @Mock
    private UserRepository repository;

    @Mock
    private UsersRepository usersRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @InjectMocks
    private MeService service;

    private Users account;
    private User person;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.openMocks(this);

        person = new User();
        person.setId(UUID.randomUUID());
        person.setName("Natália Hang");
        person.setEmail("natalia@naty.com.br");
        person.setActive("ativo");

        account = new Users();
        account.setUserName("natalia");
        account.setPassword("hash-of-senhaAtual1");
        account.setId_person(person.getId());
        account.setPermissions(List.of(permission("SUPERVISOR"), permission("ADMIN")));

        when(currentUser.account()).thenReturn(account);
        when(currentUser.person(account)).thenReturn(person);
        when(repository.save(any(User.class))).thenAnswer(invocation -> invocation.getArgument(0));

        // "hash-of-<password>" stands in for PBKDF2
        when(passwordEncoder.encode(any())).thenAnswer(invocation -> "hash-of-" + invocation.getArgument(0));
        when(passwordEncoder.matches(any(), any()))
                .thenAnswer(invocation -> ("hash-of-" + invocation.getArgument(0)).equals(invocation.getArgument(1)));
    }

    private static Permission permission(String description) {
        Permission permission = new Permission();
        permission.setDescription(description);
        return permission;
    }

    @Test
    @DisplayName("The profile carries the login name and the highest role")
    public void testGetMe() {
        MeResponse me = service.getMe();

        assertEquals(person.getId(), me.id());
        assertEquals("natalia", me.username());
        assertEquals("Natália Hang", me.name());
        assertEquals("ADMIN", me.role());
    }

    @Test
    @DisplayName("Updating the profile changes the person, never the login name")
    public void testUpdateMe() {
        MeResponse me = service.updateMe(new UpdateMeRequest(" Natália H. ", "Natalia@Naty.com.br", "(45) 99999-1234"));

        assertEquals("Natália H.", me.name());
        assertEquals("natalia@naty.com.br", me.email());
        assertEquals("45999991234", me.phone());
        assertEquals("natalia", me.username());
        verify(usersRepository, never()).save(any());
    }

    @Test
    public void testUpdateLeavesMissingFieldsAlone() {
        MeResponse me = service.updateMe(new UpdateMeRequest(null, null, "4533334444"));

        assertEquals("Natália Hang", me.name());
        assertEquals("natalia@naty.com.br", me.email());
    }

    @Test
    public void testUpdateClearsEmptyEmail() {
        assertNull(service.updateMe(new UpdateMeRequest(null, "  ", null)).email());
    }

    @Test
    public void testUpdateRejectsBadInput() {
        assertThrows(BusinessException.class, () -> service.updateMe(new UpdateMeRequest(" ", null, null)));
        assertThrows(BusinessException.class, () -> service.updateMe(new UpdateMeRequest(null, "natalia@", null)));
        assertThrows(BusinessException.class, () -> service.updateMe(new UpdateMeRequest(null, null, "12345")));
        verify(repository, never()).save(any());
    }

    @Test
    @DisplayName("A new password is checked against the current one and encoded")
    public void testChangePassword() {
        service.changePassword(new ChangePasswordRequest("senhaAtual1", "novaSenha123"));

        assertEquals("hash-of-novaSenha123", account.getPassword());
        verify(usersRepository).save(account);
    }

    @Test
    @DisplayName("A wrong current password is a 400 (BusinessException), never a 401")
    public void testChangePasswordWrongCurrent() {
        BusinessException error = assertThrows(BusinessException.class,
                () -> service.changePassword(new ChangePasswordRequest("errada", "novaSenha123")));

        assertEquals("Senha atual incorreta", error.getMessage());
        verify(usersRepository, never()).save(any());
    }

    @Test
    public void testChangePasswordRules() {
        assertThrows(BusinessException.class,
                () -> service.changePassword(new ChangePasswordRequest("senhaAtual1", "curta")));
        assertThrows(BusinessException.class,
                () -> service.changePassword(new ChangePasswordRequest("senhaAtual1", "senhaAtual1")));
        assertThrows(BusinessException.class,
                () -> service.changePassword(new ChangePasswordRequest("", "novaSenha123")));
        assertThrows(BusinessException.class, () -> service.changePassword(null));
        verify(usersRepository, never()).save(any());
    }
}
