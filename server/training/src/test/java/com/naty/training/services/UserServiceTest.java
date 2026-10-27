package com.naty.training.services;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ConflictException;
import com.naty.training.exception.UserNotFoundException;
import com.naty.training.models.Permission;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.PermissionRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

public class UserServiceTest {

    @Mock
    private UserRepository repository;

    @Mock
    private UsersRepository usersRepository;

    @Mock
    private PermissionRepository permissionRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @InjectMocks
    private UserService service;

    private User testUser;
    private UUID testUuid;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.initMocks(this);

        // Encode is mocked as identity so password assertions stay deterministic
        lenient().when(passwordEncoder.encode(anyString()))
                .thenAnswer(invocation -> invocation.getArgument(0));

        // createUser looks up the default ADMIN permission for the security user
        Permission adminPermission = new Permission();
        adminPermission.setId(1L);
        adminPermission.setDescription("ADMIN");
        lenient().when(permissionRepository.findByDescription(anyString()))
                .thenReturn(adminPermission);

        // Initialize test data
        testUuid = UUID.randomUUID();
        testUser = new User();
        testUser.setId(testUuid);
        testUser.setName("Joabe");
        testUser.setPassword("123456");
        testUser.setActive("ativo");
    }

    @Test
    public void testCreateUserSuccess() {
        User newUser = new User();
        newUser.setName("Joao");
        newUser.setPassword("654321");
        newUser.setActive("ativo");

        when(repository.save(any(User.class))).thenReturn(newUser);

        User createdUser = service.createUser(newUser);

        assertNotNull(createdUser);
        assertEquals("Joao", createdUser.getName());
        assertEquals("ativo", createdUser.getActive());
    }

    @Test
    public void testFindByIdSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testUser));

        User foundUser = service.findById(testUuid);

        assertNotNull(foundUser);
        assertEquals(testUuid, foundUser.getId());
        assertEquals("Joabe", foundUser.getName());
    }

    @Test
    public void testFindByIdNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(UserNotFoundException.class, () -> {
            service.findById(nonExistentId);
        });
    }

    @Test
    public void testFindAllSuccess() {
        User user2 = new User();
        user2.setId(UUID.randomUUID());
        user2.setName("Henrique");
        user2.setPassword("111111");
        user2.setActive("ativo");

        List<User> userList = Arrays.asList(testUser, user2);
        when(repository.findAll()).thenReturn(userList);

        List<User> allUsers = service.findAll();

        assertNotNull(allUsers);
        assertEquals(2, allUsers.size());
        assertEquals("Joabe", allUsers.get(0).getName());
        assertEquals("Henrique", allUsers.get(1).getName());
    }

    @Test
    public void testFindAllEmpty() {
        when(repository.findAll()).thenReturn(Collections.emptyList());

        List<User> allUsers = service.findAll();

        assertNotNull(allUsers);
        assertTrue(allUsers.isEmpty());
    }

    @Test
    public void testUpdateUserSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testUser));
        when(repository.save(any(User.class))).thenReturn(testUser);

        User result = service.updateUser(testUuid, testUser);

        assertNotNull(result);
        assertEquals(testUuid, result.getId());
    }

    @Test
    public void testUpdateUserNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        User nulluser = null;
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(UserNotFoundException.class, () -> {
            service.updateUser(nonExistentId, nulluser);
        });
    }

    @Test
    public void testDeleteUserSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testUser));
        doNothing().when(repository).delete(any(User.class));

        service.deleteUser(testUuid);
    }

    @Test
    public void testDeleteUserNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(UserNotFoundException.class, () -> {
            service.deleteUser(nonExistentId);
        });
    }

    @Test
    @DisplayName("The password is encoded onto the login account; the person keeps no copy")
    public void testUserPasswordIntegrity() {
        User userWithPassword = new User();
        userWithPassword.setId(testUuid);
        userWithPassword.setName("Pedro");
        userWithPassword.setPassword("999999");
        userWithPassword.setActive("ativo");

        when(passwordEncoder.encode("999999")).thenReturn("encoded-999999");
        when(repository.save(any(User.class))).thenReturn(userWithPassword);

        User createdUser = service.createUser(userWithPassword);

        assertNotNull(createdUser);
        assertNull(createdUser.getPassword());
        ArgumentCaptor<Users> account = ArgumentCaptor.forClass(Users.class);
        verify(usersRepository).save(account.capture());
        assertEquals("encoded-999999", account.getValue().getPassword());
        assertEquals(testUuid, account.getValue().getId_person());
        verify(repository, times(1)).save(any(User.class));
    }

    @Test
    @DisplayName("A login name that is already taken is a conflict, not a server error")
    public void testCreateUserDuplicateName() {
        User duplicate = new User();
        duplicate.setName("Joabe");
        duplicate.setPassword("123456");
        duplicate.setActive("ativo");

        when(usersRepository.existsByUserName("Joabe")).thenReturn(true);

        assertThrows(ConflictException.class, () -> service.createUser(duplicate));
        verify(repository, never()).save(any(User.class));
    }

    @Test
    @DisplayName("An inactive user's account is created disabled")
    public void testCreateInactiveUserIsDisabled() {
        User inactive = new User();
        inactive.setName("Pedro");
        inactive.setPassword("123456");
        inactive.setActive("desativado");

        when(repository.save(any(User.class))).thenAnswer(invocation -> invocation.getArgument(0));

        User result = service.createUser(inactive);

        assertEquals("inativo", result.getActive());
        ArgumentCaptor<Users> account = ArgumentCaptor.forClass(Users.class);
        verify(usersRepository).save(account.capture());
        assertFalse(account.getValue().getEnabled());
    }

    @Test
    @DisplayName("A new password is encoded and lands on the account login reads")
    public void testUpdatePasswordReachesAccount() {
        Users account = new Users();
        account.setPassword("old-hash");
        when(repository.findById(testUuid)).thenReturn(Optional.of(testUser));
        when(usersRepository.findByIdPerson(testUuid)).thenReturn(account);
        when(passwordEncoder.encode("novaSenha123")).thenReturn("new-hash");
        when(repository.save(any(User.class))).thenAnswer(invocation -> invocation.getArgument(0));

        User changes = new User();
        changes.setPassword("novaSenha123");
        service.updateUser(testUuid, changes);

        assertEquals("new-hash", account.getPassword());
        verify(usersRepository).save(account);
    }

    @Test
    @DisplayName("Deactivating a user disables their login")
    public void testDeactivateDisablesAccount() {
        Users account = new Users();
        account.setEnabled(true);
        when(repository.findById(testUuid)).thenReturn(Optional.of(testUser));
        when(usersRepository.findByIdPerson(testUuid)).thenReturn(account);
        when(repository.save(any(User.class))).thenAnswer(invocation -> invocation.getArgument(0));

        User changes = new User();
        changes.setActive("desativado");
        User result = service.updateUser(testUuid, changes);

        assertEquals("inativo", result.getActive());
        assertFalse(account.getEnabled());
    }

    @Test
    public void testUpdateWithUnknownSituation() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testUser));

        User changes = new User();
        changes.setActive("pendente");

        assertThrows(BusinessException.class, () -> service.updateUser(testUuid, changes));
    }

    @Test
    @DisplayName("Deleting a person also removes their login account")
    public void testDeleteUserRemovesAccount() {
        Users account = new Users();
        when(repository.findById(testUuid)).thenReturn(Optional.of(testUser));
        when(usersRepository.findByIdPerson(testUuid)).thenReturn(account);

        service.deleteUser(testUuid);

        verify(usersRepository).delete(account);
        verify(repository).delete(testUser);
    }

    @Test
    @DisplayName("Should verify user name not null on creation")
    public void testCreateUserNameNotNull() {
        User userWithName = new User();
        userWithName.setName("Vinycius");
        userWithName.setPassword("555555");
        userWithName.setActive("ativo");

        when(repository.save(any(User.class))).thenReturn(userWithName);

        User result = service.createUser(userWithName);

        assertNotNull(result.getName());
        assertNotEquals("", result.getName());
        verify(repository, times(1)).save(any(User.class));
    }
}
