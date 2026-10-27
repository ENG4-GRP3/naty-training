package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.StepNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.models.Step;
import com.naty.training.repository.StepRepository;

@Service
public class StepService {

    @Autowired
    private StepRepository repository;

    private Logger logger = Logger.getLogger(StepService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    public List<Step> findAll() {
        logger.info("Buscando todas as etapas, teste");

        return repository.findAll();
    }

    public Step findById(UUID id) {
        logger.info("Buscando uma etapa");

        return repository.findById(id)
                .orElseThrow(() -> new StepNotFoundException(id));
    }

    public Step createStep(Step step) {
        if (step.getName() == null) {
            throw new BusinessException("Não pode deixar o nome vazio");
        }

        logger.info("Criando uma etapa");

        return repository.save(step);
    }

    public Step updateStep(UUID id, Step updateData) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new StepNotFoundException(id));

        if (updateData != null) {
            if (updateData.getName() != null)
                entity.setName(updateData.getName());
            if (updateData.getDescription() != null)
                entity.setDescription(updateData.getDescription());
            if (updateData.getSituation() != null)
                entity.setSituation(updateData.getSituation());
            if (updateData.getCompleteAt() != null)
                entity.setCompleteAt(updateData.getCompleteAt());
        }

        if (entity.getName() == null || entity.getName().isBlank()) {
            throw new BusinessException("O nome não pode estar vazio");
        }
        logger.info("Atualizando uma etapa");

        return repository.save(entity);
    }

    public void deleteStep(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new StepNotFoundException(id));
        logger.info("Deletando uma etapa");
        repository.delete(entity);
    }
}
