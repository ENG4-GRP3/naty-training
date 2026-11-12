package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import com.naty.training.dto.TaskRequest;
import com.naty.training.exception.BusinessNotFoundException;
import com.naty.training.exception.TaskNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.models.Business;
import com.naty.training.models.Task;
import com.naty.training.repository.BusinessRepository;
import com.naty.training.repository.TaskRepository;

@Service
public class TaskService {

    @Autowired
    private TaskRepository repository;

    @Autowired
    private BusinessRepository businessRepository;

    Logger logger = Logger.getLogger(TaskService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    public List<Task> findAll() {
        logger.info("Procurando todos as tarefas");
        return repository.findAll();
    }

    public List<Task> findByBusiness(UUID id) {
        logger.info("Procurando todos as tarefas dessa empresa");
        return repository.findByBusinessId(id);
    }

    public Task findById(UUID id) {
        logger.info("Procurando a tarefa");
        return repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));
    }

    public Task createTask(TaskRequest request) {
        logger.info("Criando a tarefa");
        Task task = new Task();
        applyRequest(task, request);
        return repository.save(task);
    }

    public Task updateTask(UUID id, TaskRequest request) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));

        applyRequest(entity, request);
        if (request.completeAt() != null) {
            entity.setCompleteAt(request.completeAt());
        }

        return repository.save(entity);
    }

    private void applyRequest(Task task, TaskRequest request) {
        task.setName(request.name());
        task.setResponsible(request.responsible());
        task.setStep(request.step());
        task.setDepartment(request.department());
        task.setStatus(request.status());
        task.setBusiness(resolveBusiness(request.businessId()));
        task.setCompleteAt(request.completeAt());
    }

    private Business resolveBusiness(UUID businessId) {
        if (businessId == null) {
            return null;
        }
        return businessRepository.findById(businessId)
                .orElseThrow(() -> new BusinessNotFoundException(businessId));
    }

    public void deleteTask(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));

        repository.delete(entity);
    }
}
