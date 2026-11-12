package com.naty.training.controllers;

import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.naty.training.dto.TaskRequest;
import com.naty.training.dto.TaskResponse;
import com.naty.training.services.TaskService;

@RestController
@RequestMapping("/task")
public class TaskController {

    @Autowired
    private TaskService service;

    @GetMapping
    public List<TaskResponse> findAll() {
        return service.findAll().stream().map(TaskResponse::from).toList();
    }

    @GetMapping("/filter/{id}")
    public List<TaskResponse> findByBusiness(@PathVariable UUID id) {
        return service.findByBusiness(id).stream().map(TaskResponse::from).toList();
    }

    @GetMapping("/{id}")
    public TaskResponse findById(@PathVariable UUID id) {
        return TaskResponse.from(service.findById(id));
    }

    @PostMapping
    public TaskResponse createTask(@RequestBody TaskRequest request) {
        return TaskResponse.from(service.createTask(request));
    }

    @PutMapping("/{id}")
    public TaskResponse updateTask(@PathVariable UUID id, @RequestBody TaskRequest request) {
        return TaskResponse.from(service.updateTask(id, request));
    }

    @DeleteMapping("/{id}")
    public void deleteTask(@PathVariable UUID id) {
        service.deleteTask(id);
    }
}
