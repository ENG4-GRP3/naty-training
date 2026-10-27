package com.naty.training.services;

import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ConflictException;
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

    static final String ACTIVE = "ativo";
    static final String INACTIVE = "inativo";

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

            // The login name is the person's name, and users.user_name is unique
            if (usersRepository.existsByUserName(user.getName())) {
                throw new ConflictException("Já existe um usuário com o nome " + user.getName());
            }

            String active = normalizeActive(user.getActive() != null ? user.getActive() : ACTIVE);
            user.setActive(active);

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
            securityUser.setEnabled(ACTIVE.equals(active));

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

        // Login reads the password and the enabled flag from the account, not
        // from the person, so both changes have to land there
        Users account = usersRepository.findByIdPerson(id);

        if (updateData.getName() != null)
            entity.setName(updateData.getName());
        if (updateData.getPassword() != null && !updateData.getPassword().isBlank()) {
            String encodedPassword = passwordEncoder.encode(updateData.getPassword());
            entity.setPassword(encodedPassword);
            if (account != null)
                account.setPassword(encodedPassword);
        }
        if (updateData.getEmail() != null)
            entity.setEmail(updateData.getEmail());
        if (updateData.getPhone() != null)
            entity.setPhone(updateData.getPhone());
        if (updateData.getActive() != null) {
            String active = normalizeActive(updateData.getActive());
            entity.setActive(active);
            if (account != null)
                account.setEnabled(ACTIVE.equals(active));
        }

        if (account != null)
            usersRepository.save(account);
        else
            logger.warning("Pessoa " + id + " não tem conta de acesso vinculada");

        return repository.save(entity);
    }

    public void deleteUser(UUID id) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new UserNotFoundException(id));

        // Removing the account also drops its user_permission rows (Users owns the join table)
        Users account = usersRepository.findByIdPerson(id);
        if (account != null)
            usersRepository.delete(account);

        repository.delete(entity);
    }

    /**
     * Maps the situations the clients send onto the two the database accepts
     * ({@code ck_user_active}). The web sends "desativado" for an inactive user.
     */
    static String normalizeActive(String active) {
        return switch (active.trim().toLowerCase()) {
            case "ativo" -> ACTIVE;
            case "inativo", "desativado" -> INACTIVE;
            default -> throw new BusinessException("Situação inválida: " + active);
        };
    }
}
