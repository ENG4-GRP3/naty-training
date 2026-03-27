package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.models.User;
import com.naty.training.repository.UserRepository;

@Service
public class UserService {

    @Autowired
    private UserRepository repository;
    public Logger logger = Logger.getLogger(UserService.class.getName());

    public List<User> findAll() {
        logger.info("Procurando todos os usuários");
        return repository.findAll();
    }

    public User findById(UUID id) {
        logger.info("Procurando um usuário");
        return repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Nenhum usuário encontrado"));
    }

    public User createUser(User user) {
        logger.info("Criando o usuário");
        return repository.save(user);
    }

    public User updateUser(UUID id) {
        logger.info("Atualizando um usário");
        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Nenhum usuário encontrado"));
        return repository.save(entity);
    }

    public void deleteUser(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Nenhum usuário encontrado"));
        repository.delete(entity);
    }
}
