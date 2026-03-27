package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.models.Step;
import com.naty.training.repository.StepRepository;

@Service
public class StepService {

    @Autowired
    private StepRepository repository;

    private Logger logger = Logger.getLogger(StepService.class.getName());

    public List<Step> findAll() {
        logger.info("Buscando todas as etapas, teste");

        return repository.findAll();
    }

    public Step findById(UUID id) {
        logger.info("Buscando uma etapa");

        return repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Etapa não foi encontrada"));
    }

    public Step createStep(Step step) {
        if (step.getNome() == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Não pode deixar o nome vazio");
        }

        logger.info("Criando uma etapa");

        return repository.save(step);
    }

    public Step updateStep(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Id não foi encontrado"));

        if (entity.getNome() == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "O nome não pode estar vazio");
        }
        logger.info("Atualizando uma etapa");

        return repository.save(entity);
    }

    public void deleteStep(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Id não foi encontrado"));
        logger.info("Deletando uma etapa");
        repository.delete(entity);
    }
}
