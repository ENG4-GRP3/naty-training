package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.DepartmentNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import com.naty.training.models.Department;
import com.naty.training.repository.DepartmentRepository;

@Service
public class DepartmentService {

    @Autowired
    private DepartmentRepository repository;

    private static final String DEFAULT_SITUATION = "pendente";

    private Logger logger = Logger.getLogger(DepartmentService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    public List<Department> findAll() {
        logger.info("Retornando todas as filas");

        return repository.findAll();
    }

    public Department findById(UUID id) {
        logger.info("Pesquisando uma fila");
        return repository.findById(id)
                .orElseThrow(() -> new DepartmentNotFoundException(id));
    }

    public Department createRow(Department departament) {
        if (departament.getName() == null) {
            throw new BusinessException("O campo nome não pode estar vazio");
        }

        logger.info("Criando uma fila");

        // situation is NOT NULL in the database, and the clients only send a name
        if (departament.getSituation() == null) {
            departament.setSituation(DEFAULT_SITUATION);
        }

        return repository.save(departament);
    }

    public Department updateRow(UUID id, Department updateData) {
        logger.info("Atualizando uma fila");

        var entity = repository.findById(id)
                .orElseThrow(() -> new DepartmentNotFoundException(id));

        if (updateData != null) {
            if (updateData.getName() != null) {
                if (updateData.getName().isBlank()) {
                    throw new BusinessException("O campo nome não pode estar vazio");
                }
                entity.setName(updateData.getName());
            }
            if (updateData.getSituation() != null)
                entity.setSituation(updateData.getSituation());
        }

        return repository.save(entity);
    }

    public void deleteRow(UUID id) {
        logger.info("Deletando uma fila");

        var entity = repository.findById(id)
                .orElseThrow(() -> new DepartmentNotFoundException(id));
        repository.delete(entity);
    }
}
