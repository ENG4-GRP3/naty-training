package com.naty.training.services;

import com.naty.training.exception.TaskNotFoundException;
import com.naty.training.models.Business;
import com.naty.training.models.Task;
import com.naty.training.repository.TaskRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

public class TaskServiceTest {

    @Mock
    private TaskRepository repository;

    @InjectMocks
    private TaskService service;

    private Task testTask;
    private Business testBusiness;
    private UUID testUuid;
    private UUID businessUuid;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.initMocks(this);

        // Initialize test data
        testUuid = UUID.randomUUID();
        businessUuid = UUID.randomUUID();

        testBusiness = new Business();
        testBusiness.setId(businessUuid);
        testBusiness.setName("Test Business");

        testTask = new Task();
        testTask.setId(testUuid);
        testTask.setName("Test Task");
        testTask.setResponsible("Joao");
        testTask.setBusiness(testBusiness);
        testTask.setStep("Step 1");
        testTask.setDepartment("Department 1");
        testTask.setCreatedAt(LocalDateTime.now());
        testTask.setStatus("pendente");
    }

    @Test
    public void testCreateTaskSuccess() {
        Task newTask = new Task();
        newTask.setName("New Task");
        newTask.setResponsible("Joabe");
        newTask.setBusiness(testBusiness);
        newTask.setStep("Step 1");
        newTask.setDepartment("HR");
        newTask.setStatus("pendente");

        when(repository.save(any(Task.class))).thenReturn(newTask);

        Task createdTask = service.createTask(newTask);

        assertNotNull(createdTask);
        assertEquals("New Task", createdTask.getName());
        assertEquals("Joabe", createdTask.getResponsible());
    }

    @Test
    public void testFindByIdSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));

        Task foundTask = service.findById(testUuid);

        assertNotNull(foundTask);
        assertEquals(testUuid, foundTask.getId());
        assertEquals("Test Task", foundTask.getName());
    }

    @Test
    public void testFindByIdNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(TaskNotFoundException.class, () -> {
            service.findById(nonExistentId);
        });
    }

    @Test
    public void testFindAllSuccess() {
        Task task2 = new Task();
        task2.setId(UUID.randomUUID());
        task2.setName("Another Task");
        task2.setResponsible("Pedro");
        task2.setBusiness(testBusiness);
        task2.setStep("Step 2");
        task2.setDepartment("IT");
        task2.setStatus("agendado");

        List<Task> taskList = Arrays.asList(testTask, task2);
        when(repository.findAll()).thenReturn(taskList);

        List<Task> allTasks = service.findAll();

        assertNotNull(allTasks);
        assertEquals(2, allTasks.size());
        assertEquals("Test Task", allTasks.get(0).getName());
        assertEquals("Another Task", allTasks.get(1).getName());
    }

    @Test
    public void testFindAllEmpty() {
        when(repository.findAll()).thenReturn(Collections.emptyList());

        List<Task> allTasks = service.findAll();

        assertNotNull(allTasks);
        assertTrue(allTasks.isEmpty());
    }

    @Test
    public void testFindByBusinessSuccess() {
        Task task2 = new Task();
        task2.setId(UUID.randomUUID());
        task2.setName("Business Task 2");
        task2.setBusiness(testBusiness);
        task2.setStatus("em treinamento");

        List<Task> businessTasks = Arrays.asList(testTask, task2);
        when(repository.findByBusinessId(businessUuid)).thenReturn(businessTasks);

        List<Task> result = service.findByBusiness(businessUuid);

        assertNotNull(result);
        assertEquals(2, result.size());
        assertTrue(result.stream().allMatch(t -> t.getBusiness().getId().equals(businessUuid)));
    }

    @Test
    public void testFindByBusinessEmpty() {
        UUID businessId = UUID.randomUUID();
        when(repository.findByBusinessId(businessId)).thenReturn(Collections.emptyList());

        List<Task> result = service.findByBusiness(businessId);

        assertNotNull(result);
        assertTrue(result.isEmpty());
    }

    @Test
    public void testUpdateTaskSuccess() {
        Task updatedData = new Task();
        updatedData.setName("Updated Task");
        updatedData.setResponsible("Henrique");
        updatedData.setBusiness(testBusiness);
        updatedData.setStep("Step 2");
        updatedData.setDepartment("Updated Department");
        updatedData.setStatus("concluido");
        updatedData.setCompleteAt(LocalDateTime.now());

        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        when(repository.save(any(Task.class))).thenReturn(testTask);

        Task result = service.updateTask(testUuid, updatedData);

        assertNotNull(result);
        assertEquals("Updated Task", result.getName());
    }

    @Test
    public void testUpdateTaskNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        Task updatedData = new Task();
        updatedData.setName("Updated Task");

        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(TaskNotFoundException.class, () -> {
            service.updateTask(nonExistentId, updatedData);
        });
    }

    @Test
    public void testDeleteTaskSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        doNothing().when(repository).delete(any(Task.class));

        service.deleteTask(testUuid);
    }

    @Test
    public void testDeleteTaskNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(TaskNotFoundException.class, () -> {
            service.deleteTask(nonExistentId);
        });
    }

    @Test
    public void testUpdateTaskWithCompleteAtTimestamp() {
        LocalDateTime completeTime = LocalDateTime.now();
        Task updatedData = new Task();
        updatedData.setName("Completed Task");
        updatedData.setResponsible("Vinycius");
        updatedData.setBusiness(testBusiness);
        updatedData.setStep("Step 1");
        updatedData.setDepartment("Department 1");
        updatedData.setStatus("concluido");
        updatedData.setCompleteAt(completeTime);

        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        when(repository.save(any(Task.class))).thenReturn(testTask);

        Task result = service.updateTask(testUuid, updatedData);

        assertNotNull(result);
    }

}
