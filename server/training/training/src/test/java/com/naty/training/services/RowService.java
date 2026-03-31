package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.models.Row;
import com.naty.training.repository.RowRepository;

@Service
public class RowService {

    @Autowired
    private RowRepository repository;

    private Logger logger = Logger.getLogger(RowService.class.getName());

    public List<Row> findAll() {
        logger.info("Retornando todas as filas");

        return repository.findAll();
    }

    // public Row findById(UUID id){
    // logger.info("Retornando uma fila");

    // return repository.findById(id); //add exception
    // }

    public Row createRow(Row row) {
        logger.info("Criando uma fila");
        row = new Row();
        row.setId(UUID.randomUUID());
        row.setName("Comercial");
        row.setSituation("Ativo");
        return row;
    }
}
