package com.naty.training.services;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.DepartmentNotFoundException;
import com.naty.training.models.Department;
import com.naty.training.repository.DepartmentRepository;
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
    }

    @Test
    public void testDeleteNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(DepartmentNotFoundException.class, () -> {
            service.deleteRow(nonExistentId);
        });
    }

}
