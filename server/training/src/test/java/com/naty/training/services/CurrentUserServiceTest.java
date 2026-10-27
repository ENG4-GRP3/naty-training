package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.context.SecurityContextHolder;

import com.naty.training.exception.ForbiddenException;
import com.naty.training.exception.UserNotFoundException;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

public class CurrentUserServiceTest {

    @Mock
    private UsersRepository usersRepository;

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private CurrentUserService service;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.openMocks(this);
    }

    @AfterEach
    public void clearContext() {
        SecurityContextHolder.clearContext();
    }

    private void signIn(String username) {
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(username, "", AuthorityUtils.createAuthorityList("ADMIN")));
    }

    @Test
    public void testResolvesAccountAndPerson() {
        UUID personId = UUID.randomUUID();
        Users account = new Users();
        account.setId_person(personId);
        User person = new User();
        person.setId(personId);
        signIn("natalia");
        when(usersRepository.findByUsername("natalia")).thenReturn(account);
        when(userRepository.findById(personId)).thenReturn(Optional.of(person));

        Users resolved = service.account();

        assertSame(account, resolved);
        assertSame(person, service.person(resolved));
    }

    @Test
    public void testAnonymousCallerIsRejected() {
        SecurityContextHolder.getContext().setAuthentication(new AnonymousAuthenticationToken(
                "key", "anonymousUser", AuthorityUtils.createAuthorityList("ROLE_ANONYMOUS")));

        assertThrows(ForbiddenException.class, () -> service.account());
    }

    @Test
    public void testAccountRemovedSinceTheTokenWasIssued() {
        signIn("removido");

        assertThrows(UserNotFoundException.class, () -> service.account());
    }

    @Test
    public void testHighestRole() {
        assertEquals("ADMIN", CurrentUserService.highestRole(List.of("COMMMON_USER", "ADMIN")));
        assertEquals("SUPERVISOR", CurrentUserService.highestRole(List.of("SUPERVISOR", "COMMMON_USER")));
        assertEquals("COMMMON_USER", CurrentUserService.highestRole(List.of("COMMMON_USER")));
        assertNull(CurrentUserService.highestRole(List.of()));
    }
}
