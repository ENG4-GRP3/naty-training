package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.models.Task;
import com.naty.training.repository.TaskRepository;

@Service
public class TaskService {

    @Autowired
    private TaskRepository repository;
    Logger logger = Logger.getLogger(TaskService.class.getName());

    public List<Task> findAll() {
        logger.info("Procurando todos as tarefas");
        return repository.findAll();
    }

    public Task findById(UUID id) {
        logger.info("Procurando a tarefa");
        return repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Tarefa não foi encontrada"));
    }

    public Task createTask(Task task) {
        logger.info("Criando a tarefa");
        return repository.save(task);
    }

    public Task updateTask(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Tarefa não foi encontrada"));

        return repository.save(entity);
    }

    public void deleteTask(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Tarefa não foi encontrada"));

        repository.delete(entity);
    }
}
