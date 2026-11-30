package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import com.naty.training.exception.ForbiddenException;
import com.naty.training.models.Permission;
import com.naty.training.models.Task;
import com.naty.training.models.Users;
import com.naty.training.repository.TaskAssignmentRepository;

public class TaskAccessServiceTest {

    @Mock
    private CurrentUserService currentUser;

    @Mock
    private TaskAssignmentRepository assignmentRepository;

    @InjectMocks
    private TaskAccessService service;

    private final UUID personId = UUID.randomUUID();
    private final Task assigned = task("Assigned", "Natália");
    private final Task responsible = task("Responsible", "maria");
    private final Task other = task("Other", "Natália");
    private final List<Task> all = List.of(assigned, responsible, other);

    @BeforeEach
    public void setup() {
        MockitoAnnotations.openMocks(this);
        when(assignmentRepository.findTaskIdsByPersonId(personId)).thenReturn(List.of(assigned.getId()));
    }

    private static Task task(String name, String responsible) {
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setName(name);
        task.setResponsible(responsible);
        return task;
    }

    private void signIn(String... roles) {
        List<Permission> permissions = new ArrayList<>();
        for (String role : roles) {
            Permission permission = new Permission();
            permission.setDescription(role);
            permissions.add(permission);
        }
        Users account = new Users();
        account.setUserName("maria");
        account.setId_person(personId);
        account.setPermissions(permissions);
        when(currentUser.account()).thenReturn(account);
    }

    @Test
    @DisplayName("ADMIN and SUPERVISOR reach every task")
    public void testPrivilegedReachEverything() {
        for (String role : List.of("ADMIN", "SUPERVISOR")) {
            signIn(role);

            assertEquals(all, service.visible(all));
            all.forEach(task -> assertDoesNotThrow(() -> service.requireAccess(task)));
        }
        verifyNoInteractions(assignmentRepository);
    }

    @Test
    @DisplayName("A USER reaches only tasks assigned to them or that they are responsible for")
    public void testUserReachesOwnTasks() {
        for (String role : List.of("COMMMON_USER", "COMMON_USER")) {
            signIn(role);

            assertEquals(List.of(assigned, responsible), service.visible(all));
            assertDoesNotThrow(() -> service.requireAccess(assigned));
            assertDoesNotThrow(() -> service.requireAccess(responsible));
            assertThrows(ForbiddenException.class, () -> service.requireAccess(other));
        }
    }

    @Test
    @DisplayName("An account without a role is treated as a USER")
    public void testNoRoleReachesOwnTasks() {
        signIn();

        assertEquals(List.of(assigned, responsible), service.visible(all));
    }

    @Test
    @DisplayName("A task without a responsible belongs to nobody by name")
    public void testBlankResponsibleIsNobodys() {
        assertFalse(TaskAccessService.isOwn(task("Free", null), null, Set.of()));
        assertFalse(TaskAccessService.isOwn(task("Free", null), "maria", Set.of()));
        assertFalse(TaskAccessService.isOwn(task("Free", ""), "maria", Set.of()));
    }
}
