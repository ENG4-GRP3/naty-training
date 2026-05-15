package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import com.naty.training.exception.TaskNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.models.Task;
import com.naty.training.repository.TaskRepository;

@Service
public class TaskService {

    @Autowired
    private TaskRepository repository;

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

    public Task createTask(Task task) {
        logger.info("Criando a tarefa");
        return repository.save(task);
    }

    public Task updateTask(UUID id, Task task) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));

        entity.setName(task.getName());
        entity.setResponsible(task.getResponsible());
        entity.setBusiness(task.getBusiness());
        entity.setStep(task.getStep());
        entity.setDepartment(task.getDepartment());
        entity.setStatus(task.getStatus());
        if (task.getCompleteAt() != null) {
            entity.setCompleteAt(task.getCompleteAt());
        }

        return repository.save(entity);
    }

    public void deleteTask(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));

        repository.delete(entity);
    }
}
