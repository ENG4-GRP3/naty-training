package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.models.Department;
import com.naty.training.repository.DepartmentRepository;

@Service
public class DepartmentService {

    @Autowired
    private DepartmentRepository repository;

    private Logger logger = Logger.getLogger(DepartmentService.class.getName());

    public List<Department> findAll() {
        logger.info("Retornando todas as filas");

        return repository.findAll();
    }

    public Department findById(UUID id) {
        logger.info("Pesquisando uma fila");
        return repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Nenhuma fila foi encontrada"));
    }

    public Department createRow(Department departament) {
        if (departament.getName() == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "O campo nome não pode estar vazio");
        }

        logger.info("Criando uma fila");

        return repository.save(departament);
    }

    public Department updateRow(UUID id) {
        logger.info("Atualizando uma fila");

        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Fila não encontrada"));
        return repository.save(entity);
    }

    public void deleteRow(UUID id) {
        logger.info("Deletando uma fila");

        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Fila não foi encontrada"));
        repository.delete(entity);
    }
}
