package com.naty.training.services;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ConflictException;
import com.naty.training.exception.DepartmentNotFoundException;
import com.naty.training.exception.ForbiddenException;
import com.naty.training.models.Department;
import com.naty.training.models.Task;
import com.naty.training.repository.DepartmentRepository;
import com.naty.training.repository.TaskRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.beans.factory.annotation.Autowired;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

public class DepartmentServiceTest {

    @Mock
    private DepartmentRepository repository;

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private CurrentUserService currentUser;

    @Autowired
    @InjectMocks
    private DepartmentService service;

    private Department testDepartment;
    private UUID testUuid;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.initMocks(this);

        // Initialize test data
        testUuid = UUID.randomUUID();
        testDepartment = new Department();
        testDepartment.setId(testUuid);
        testDepartment.setName("Test Department");
        testDepartment.setSituation("pendente");
    }

    @Test
    public void testCreateSuccess() {
        Department newDepartment = new Department();
        newDepartment.setName("New Department");
        newDepartment.setSituation("agendado");

        when(repository.save(any(Department.class))).thenReturn(newDepartment);

        Department createdDepartment = service.createRow(newDepartment);

        assertNotNull(createdDepartment);
        assertEquals("New Department", createdDepartment.getName());
        assertEquals("agendado", createdDepartment.getSituation());
    }

    @Test
    public void testCreateWithNullName() {
        Department newDepartment = new Department();
        newDepartment.setName(null);
        newDepartment.setSituation("agendado");

        assertThrows(BusinessException.class, () -> {
            service.createRow(newDepartment);
        });
    }

    @Test
    public void testFindByIdSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));

        Department foundDepartment = service.findById(testUuid);

        assertNotNull(foundDepartment);
        assertEquals(testUuid, foundDepartment.getId());
        assertEquals("Test Department", foundDepartment.getName());
    }

    @Test
    public void testFindByIdNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(DepartmentNotFoundException.class, () -> {
            service.findById(nonExistentId);
        });
    }

    @Test
    public void testFindAllSuccess() {
        Department department2 = new Department();
        department2.setId(UUID.randomUUID());
        department2.setName("Another Department");
        department2.setSituation("concluido");

        List<Department> departmentList = Arrays.asList(testDepartment, department2);
        when(repository.findAll()).thenReturn(departmentList);

        List<Department> allDepartments = service.findAll();

        assertNotNull(allDepartments);
        assertEquals(2, allDepartments.size());
        assertEquals("Test Department", allDepartments.get(0).getName());
        assertEquals("Another Department", allDepartments.get(1).getName());
    }

    @Test
    public void testFindAllEmpty() {
        when(repository.findAll()).thenReturn(Collections.emptyList());

        List<Department> allDepartments = service.findAll();

        assertNotNull(allDepartments);
        assertTrue(allDepartments.isEmpty());
    }

    @Test
    public void testCreateDefaultsSituation() {
        Department newDepartment = new Department();
        newDepartment.setName("Suporte");

        when(repository.save(any(Department.class))).thenAnswer(invocation -> invocation.getArgument(0));

        Department createdDepartment = service.createRow(newDepartment);

        assertEquals("pendente", createdDepartment.getSituation());
    }

    @Test
    public void testUpdateSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));
        when(repository.save(any(Department.class))).thenAnswer(invocation -> invocation.getArgument(0));

        Department changes = new Department();
        changes.setName("Renamed Department");

        Department result = service.updateRow(testUuid, changes);

        assertNotNull(result);
        assertEquals(testUuid, result.getId());
        assertEquals("Renamed Department", result.getName());
        // Fields left out of the request keep their value
        assertEquals("pendente", result.getSituation());
    }

    @Test
    public void testUpdateWithBlankName() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));

        Department changes = new Department();
        changes.setName("  ");

        assertThrows(BusinessException.class, () -> {
            service.updateRow(testUuid, changes);
        });
    }

    @Test
    public void testUpdateNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(DepartmentNotFoundException.class, () -> {
            service.updateRow(nonExistentId, new Department());
        });
    }

    @Test
    public void testDeleteSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));
        doNothing().when(repository).delete(any(Department.class));

        service.deleteRow(testUuid);

        verify(repository).delete(testDepartment);
    }

    @Test
    public void testDeleteNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(DepartmentNotFoundException.class, () -> {
            service.deleteRow(nonExistentId);
        });
    }

    @Test
    public void onlyAnAdminWrites() {
        when(currentUser.requireAdmin()).thenThrow(new ForbiddenException("não"));
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));

        assertThrows(ForbiddenException.class, () -> service.createRow(named("Suporte")));
        assertThrows(ForbiddenException.class, () -> service.updateRow(testUuid, named("Suporte")));
        assertThrows(ForbiddenException.class, () -> service.deleteRow(testUuid));

        verify(repository, never()).save(any());
        verify(repository, never()).delete(any());
    }

    @Test
    public void anyoneReads() {
        when(currentUser.requireAdmin()).thenThrow(new ForbiddenException("não"));
        when(repository.findAll()).thenReturn(List.of(testDepartment));
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));

        assertEquals(1, service.findAll().size());
        assertEquals(testDepartment, service.findById(testUuid));
    }

    @Test
    public void createTrimsTheNameAndIgnoresAnIdInTheRequest() {
        when(repository.save(any(Department.class))).thenAnswer(invocation -> invocation.getArgument(0));
        Department request = named("  Suporte N2 ");
        request.setId(testUuid);

        Department created = service.createRow(request);

        assertEquals("Suporte N2", created.getName());
        // With the id, save() would overwrite that queue
        assertNull(created.getId());
    }

    @Test
    public void refusesNamesTheTagsCannotHold() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));

        for (String name : List.of("", "   ", "Suporte,Analista", "x".repeat(101))) {
            assertThrows(BusinessException.class, () -> service.createRow(named(name)), name);
            assertThrows(BusinessException.class, () -> service.updateRow(testUuid, named(name)), name);
        }
        verify(repository, never()).save(any());
    }

    @Test
    public void refusesAnotherQueuesName() {
        when(repository.existsByNameIgnoreCase("suporte")).thenReturn(true);
        when(repository.existsByNameIgnoreCaseAndIdNot("suporte", testUuid)).thenReturn(true);
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));

        ConflictException refused = assertThrows(ConflictException.class,
                () -> service.createRow(named("suporte")));
        assertEquals("Já existe uma fila com o nome suporte", refused.getMessage());
        assertThrows(ConflictException.class, () -> service.updateRow(testUuid, named("suporte")));

        assertEquals("Test Department", testDepartment.getName());
        verify(repository, never()).save(any());
    }

    @Test
    public void renamingCarriesTheNewNameToTheTasksTaggedWithIt() {
        testDepartment.setName("Suporte");
        Task tagged = taskTagged("Analista,Suporte");
        Task similar = taskTagged("Suporte N2");
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));
        when(repository.save(any(Department.class))).thenAnswer(invocation -> invocation.getArgument(0));
        when(taskRepository.findByDepartmentContainingIgnoreCase("Suporte"))
                .thenReturn(List.of(tagged, similar));

        Department renamed = service.updateRow(testUuid, named("Atendimento"));

        assertEquals("Atendimento", renamed.getName());
        assertEquals("Analista,Atendimento", tagged.getDepartment());
        verify(taskRepository).save(tagged);
        // Its tag only contains the old name
        assertEquals("Suporte N2", similar.getDepartment());
        verify(taskRepository, never()).save(similar);
    }

    @Test
    public void aRenameThatWouldNotFitATaskChangesNothing() {
        testDepartment.setName("S");
        Task full = taskTagged("S," + "x".repeat(250));
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));
        when(taskRepository.findByDepartmentContainingIgnoreCase("S")).thenReturn(List.of(full));

        assertThrows(BusinessException.class, () -> service.updateRow(testUuid, named("Atendimento")));

        assertEquals("S", testDepartment.getName());
        verify(taskRepository, never()).save(any());
        verify(repository, never()).save(any());
    }

    @Test
    public void savingTheSameNameTouchesNoTask() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));
        when(repository.save(any(Department.class))).thenAnswer(invocation -> invocation.getArgument(0));

        service.updateRow(testUuid, named("Test Department"));

        verifyNoInteractions(taskRepository);
    }

    @Test
    public void renamesWholeTagsInAnyCaseAndKeepsOneOfEach() {
        assertEquals("N1", DepartmentService.withTagRenamed("Suporte", "Suporte", "N1"));
        assertEquals("N1,Analista", DepartmentService.withTagRenamed("suporte, Analista", "Suporte", "N1"));
        assertEquals("N1", DepartmentService.withTagRenamed("Suporte,N1", "Suporte", "N1"));
        assertEquals("SUPORTE", DepartmentService.withTagRenamed("Suporte", "Suporte", "SUPORTE"));
        assertEquals("Suporte N2, X", DepartmentService.withTagRenamed("Suporte N2, X", "Suporte", "N1"));
    }

    @Test
    public void aQueueWithTasksAssignedIsNotDeleted() {
        testDepartment.setName("Suporte");
        when(repository.findById(testUuid)).thenReturn(Optional.of(testDepartment));
        when(taskRepository.countByAssigneeDepartmentId(testUuid)).thenReturn(1L, 3L);

        ConflictException one = assertThrows(ConflictException.class, () -> service.deleteRow(testUuid));
        assertEquals("A fila Suporte tem 1 tarefa atribuída a ela. Mude a atribuição antes de excluir a fila.",
                one.getMessage());
        ConflictException many = assertThrows(ConflictException.class, () -> service.deleteRow(testUuid));
        assertTrue(many.getMessage().contains("3 tarefas atribuídas"));

        verify(repository, never()).delete(any());
    }

    private static Department named(String name) {
        Department department = new Department();
        department.setName(name);
        return department;
    }

    private static Task taskTagged(String department) {
        Task task = new Task();
        task.setId(UUID.randomUUID());
        task.setName("Treinar caixa");
        task.setDepartment(department);
        return task;
    }

}
