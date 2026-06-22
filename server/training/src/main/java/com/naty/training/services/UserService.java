package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import com.naty.training.exception.UserNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.naty.training.models.User;
import com.naty.training.repository.UserRepository;

@Service
public class UserService {

    @Autowired
    private UserRepository repository;

    public Logger logger = Logger.getLogger(UserService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    public List<User> findAll() {
        logger.info("Procurando todos os usuários");
        return repository.findAll();
    }

    public User findById(UUID id) {
        logger.info("Procurando um usuário");
        return repository.findById(id)
                .orElseThrow(() -> new UserNotFoundException(id));
    }

    public User createUser(User user) {
        logger.info("Criando o usuário");
        return repository.save(user);
    }

    public User updateUser(UUID id, User updateData) {
        logger.info("Atualizando um usário");
        var entity = repository.findById(id)
                .orElseThrow(() -> new UserNotFoundException(id));

        if (updateData.getName() != null)
            entity.setName(updateData.getName());
        if (updateData.getPassword() != null)
            entity.setPassword(updateData.getPassword());
        if (updateData.getEmail() != null)
            entity.setEmail(updateData.getEmail());
        if (updateData.getPhone() != null)
            entity.setPhone(updateData.getPhone());
        if (updateData.getActive() != null)
            entity.setActive(updateData.getActive());

        return repository.save(entity);
    }

    public void deleteUser(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new UserNotFoundException(id));
        repository.delete(entity);
    }
}
