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

import com.naty.training.models.Departament;
import com.naty.training.services.DepartamentService;

@RestController
@RequestMapping("/departament")
public class DepartamentController {

    @Autowired
    private DepartamentService service;

    @GetMapping
    public List<Departament> findAll() {
        return service.findAll();
    }

    @GetMapping("/{id}")
    public Departament findById(@PathVariable UUID id) {
        return service.findById(id);
    }

    @PostMapping
    public Departament createRow(@RequestBody Departament row) {
        return service.createRow(row);
    }

    @PutMapping("/{id}")
    public Departament updateRow(@PathVariable UUID id) {
        return service.updateRow(id);
    }

    @DeleteMapping("/{id}")
    public void deleteRow(@PathVariable UUID id) {
        service.deleteRow(id);
    }

}
