package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.naty.training.exception.UserNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import com.naty.training.models.Permission;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.PermissionRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

@Service
public class UserService {

    @Autowired
    private UserRepository repository;

    @Autowired
    private UsersRepository usersRepository;

    @Autowired
    private PermissionRepository permissionRepository;

    @Autowired
    private PasswordEncoder passwordEncoder;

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
        try {

            logger.info("Criando o usuário");

            String encodedPassword = passwordEncoder.encode(user.getPassword());

            user.setPassword(encodedPassword);

            User savedperson = repository.save(user);

            logger.info("Person salvo");
            Users securityUser = new Users();

            securityUser.setUserName(savedperson.getName());
            securityUser.setPassword(encodedPassword);
            securityUser.setId_person(savedperson.getId());

            securityUser.setAccountNonExpired(true);
            securityUser.setAccountNonLocked(true);
            securityUser.setCredentialsNonExpired(true);
            securityUser.setEnabled(true);

            Permission permission = permissionRepository.findByDescription("ADMIN");

            securityUser.setPermissions(List.of(permission));

            usersRepository.save(securityUser);

            return savedperson;

        } catch (Exception e) {

            logger.severe("ERRO: " + e.getMessage());

            e.printStackTrace();

            throw e;
        }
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
