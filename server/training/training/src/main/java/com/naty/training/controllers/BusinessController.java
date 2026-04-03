package com.naty.training.controllers;

import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.models.Business;
import com.naty.training.services.BusinessService;

@RestController
@RequestMapping("/business")
public class BusinessController {

    @Autowired
    private BusinessService service;

    @GetMapping()
    public List<Business> findAll() {
        return service.findAll();
    }

    @GetMapping("/{id}")
    public Business findById(@PathVariable UUID id) {
        if (id == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Precisa informar um id");
        }
        return service.findById(id);
    }

    @PostMapping()
    public Business createBusiness(@RequestBody Business business) {
        return service.createBusiness(business);
    }

    @PutMapping("/{id}")
    public Business updatadeBusiness(@RequestParam UUID id) {
        if (id == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Precisa informar um id");
        }
        return service.updateBusiness(id);
    }

    @DeleteMapping("/{id}")
    public void deleteBusiness(@RequestParam UUID id) {
        if (id == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Precisa informar um id");
        }
        service.deleteBusiness(id);
    }

}
