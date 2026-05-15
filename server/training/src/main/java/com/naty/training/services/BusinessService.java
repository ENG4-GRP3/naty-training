package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.exception.BusinessNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import com.naty.training.models.Business;
import com.naty.training.repository.BusinessRepository;

@Service
public class BusinessService {

    @Autowired
    private BusinessRepository repository;

    public Logger logger = Logger.getLogger(BusinessService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    public List<Business> findAll() {
        logger.info("Procurando todas as empresas");
        return repository.findAll();
    }

    public Business findById(UUID id) {
        logger.info("Procurando empresa especifica");
        return repository.findById(id)
                .orElseThrow(() -> new BusinessNotFoundException(id));
    }

    public Business createBusiness(Business business) {
        logger.info("Criando uma empresa");
        return repository.save(business);
    }

    public Business updateBusiness(UUID id, Business updatedData) {
        logger.info("Atualizando a empresa");

        var entity = repository.findById(id)
                .orElseThrow(() -> new BusinessNotFoundException(id));

        // Verifica se foi alterado...
        if (updatedData.getName() != null)
            entity.setName(updatedData.getName());
        if (updatedData.getCnpj() != null)
            entity.setCnpj(updatedData.getCnpj());
        if (updatedData.getPhone() != null)
            entity.setPhone(updatedData.getPhone());
        if (updatedData.getAddress() != null)
            entity.setAddress(updatedData.getAddress());
        if (updatedData.getEmail() != null)
            entity.setEmail(updatedData.getEmail());
        if (updatedData.getSituation() != null)
            entity.setSituation(updatedData.getSituation());

        return repository.save(entity);
    }

    public void deleteBusiness(UUID id) {
        logger.info("Deletando a empresa");
        var entity = repository.findById(id)
                .orElseThrow(() -> new BusinessNotFoundException(id));
        repository.delete(entity);
    }
}