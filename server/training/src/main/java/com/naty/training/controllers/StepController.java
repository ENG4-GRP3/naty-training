package com.naty.training.controllers;

import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.naty.training.models.Step;
import com.naty.training.services.StepService;

@RestController
@RequestMapping("/step")
public class StepController {

    @Autowired
    private StepService service;

    @GetMapping
    public List<Step> findAll() {
        return service.findAll();
    }

    @GetMapping("/{id}")
    public Step findById(@PathVariable UUID id) {
        return service.findById(id);
    }

    @PostMapping
    public Step createStep(@RequestBody Step step) {
        return service.createStep(step);
    }

    @PutMapping("/{id}")
    public Step updateStep(@PathVariable UUID id, @RequestBody Step step) {
        return service.updateStep(id, step);
    }

}
