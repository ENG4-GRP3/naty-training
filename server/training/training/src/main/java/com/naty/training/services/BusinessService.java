package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.models.Business;
import com.naty.training.repository.BusinessRepository;

@Service
public class BusinessService {

    @Autowired
    private BusinessRepository repository;
    public Logger logger = Logger.getLogger(BusinessService.class.getName());

    public List<Business> findAll() {
        logger.info("Procurando todas as empresas");
        return repository.findAll();
    }

    public Business findById(UUID id) {
        logger.info("Procurando empresa especifica");

        return repository.findById(id)
                .orElseThrow(
                        () -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Nenhuma empresa foi encontrada"));
    }

    public Business createBusiness(Business business) {
        logger.info("Criando uma empresa");

        return repository.save(business);
    }

    public Business updateBusiness(UUID id) {
        logger.info("Atualizando a empresa");

        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "A empresa não foi encontrada"));
        return repository.save(entity);
    }

    public void deleteBusiness(UUID id) {
        logger.info("Deletando a empresa");

        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "A empresa não foi encontrada"));

        repository.delete(entity);
    }
}
