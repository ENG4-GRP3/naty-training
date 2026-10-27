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

import com.naty.training.models.Department;
import com.naty.training.services.DepartmentService;

@RestController
@RequestMapping("/department")
public class DepartmentController {

    @Autowired
    private DepartmentService service;

    @GetMapping
    public List<Department> findAll() {
        return service.findAll();
    }

    @GetMapping("/{id}")
    public Department findById(@PathVariable UUID id) {
        return service.findById(id);
    }

    @PostMapping
    public Department createRow(@RequestBody Department departament) {
        return service.createRow(departament);
    }

    @PutMapping("/{id}")
    public Department updateRow(@PathVariable UUID id, @RequestBody Department departament) {
        return service.updateRow(id, departament);
    }

    @DeleteMapping("/{id}")
    public void deleteRow(@PathVariable UUID id) {
        service.deleteRow(id);
    }

}
