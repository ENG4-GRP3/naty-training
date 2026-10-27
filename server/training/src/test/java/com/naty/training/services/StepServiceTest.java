package com.naty.training.services;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.StepNotFoundException;
import com.naty.training.models.Step;
import com.naty.training.repository.StepRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

public class StepServiceTest {

    @Mock
    private StepRepository repository;

    @InjectMocks
    private StepService service;

    private Step testStep;
    private UUID testUuid;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.initMocks(this);

        // Initialize test data
        testUuid = UUID.randomUUID();
        testStep = new Step();
        testStep.setId(testUuid);
        testStep.setName("Test Step");
        testStep.setSituation("pendente");
    }

    @Test
    public void testCreateStepSuccess() {
        Step newStep = new Step();
        newStep.setName("New Step");
        newStep.setSituation("pendente");

        when(repository.save(any(Step.class))).thenReturn(newStep);

        Step createdStep = service.createStep(newStep);

        assertNotNull(createdStep);
        assertEquals("New Step", createdStep.getName());
        assertEquals("pendente", createdStep.getSituation());
    }

    @Test
    public void testCreateStepWithNullName() {
        Step newStep = new Step();
        newStep.setName(null);
        newStep.setSituation("pendente");

        assertThrows(BusinessException.class, () -> {
            service.createStep(newStep);
        });
    }

    @Test
    public void testFindByIdSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testStep));

        Step foundStep = service.findById(testUuid);

        assertNotNull(foundStep);
        assertEquals(testUuid, foundStep.getId());
        assertEquals("Test Step", foundStep.getName());
    }

    @Test
    public void testFindByIdNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(StepNotFoundException.class, () -> {
            service.findById(nonExistentId);
        });
    }

    @Test
    public void testFindAllSuccess() {
        Step step2 = new Step();
        step2.setId(UUID.randomUUID());
        step2.setName("Another Step");
        step2.setSituation("concluido");

        List<Step> stepList = Arrays.asList(testStep, step2);
        when(repository.findAll()).thenReturn(stepList);

        List<Step> allSteps = service.findAll();

        assertNotNull(allSteps);
        assertEquals(2, allSteps.size());
        assertEquals("Test Step", allSteps.get(0).getName());
        assertEquals("Another Step", allSteps.get(1).getName());
    }

    @Test
    public void testFindAllEmpty() {
        when(repository.findAll()).thenReturn(Collections.emptyList());

        List<Step> allSteps = service.findAll();

        assertNotNull(allSteps);
        assertTrue(allSteps.isEmpty());
    }

    @Test
    public void testUpdateStepSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testStep));
        when(repository.save(any(Step.class))).thenAnswer(invocation -> invocation.getArgument(0));

        Step changes = new Step();
        changes.setName("Renamed Step");

        Step result = service.updateStep(testUuid, changes);

        assertNotNull(result);
        assertEquals(testUuid, result.getId());
        assertEquals("Renamed Step", result.getName());
    }

    @Test
    public void testUpdateStepNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(StepNotFoundException.class, () -> {
            service.updateStep(nonExistentId, new Step());
        });
    }

    @Test
    public void testUpdateStepWithNullName() {
        Step stepWithNullName = new Step();
        stepWithNullName.setId(testUuid);
        stepWithNullName.setName(null);

        when(repository.findById(testUuid)).thenReturn(Optional.of(stepWithNullName));

        assertThrows(BusinessException.class, () -> {
            service.updateStep(testUuid, new Step());
        });
    }

    @Test
    public void testDeleteStepSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testStep));
        doNothing().when(repository).delete(any(Step.class));

        service.deleteStep(testUuid);
    }

    @Test
    public void testDeleteStepNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(StepNotFoundException.class, () -> {
            service.deleteStep(nonExistentId);
        });
    }
}
