package com.naty.training.services;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.logging.Logger;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ConflictException;
import com.naty.training.exception.UserNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import com.naty.training.models.Department;
import com.naty.training.models.Permission;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.DepartmentRepository;
import com.naty.training.repository.PermissionRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;
import com.naty.training.security.Roles;

/**
 * The people and their login accounts. ADMIN and SUPERVISOR only: a USER reaches just
 * their own profile, through {@code /user/me}.
 */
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

    @Autowired
    private DepartmentRepository departmentRepository;

    @Autowired
    private CurrentUserService currentUser;

    @Autowired
    private AssignmentService assignmentService;

    public Logger logger = Logger.getLogger(UserService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    public List<User> findAll() {
        currentUser.requirePrivileged();
        logger.info("Procurando todos os usuários");
        List<User> people = repository.findAll();
        if (!people.isEmpty()) {
            Map<UUID, String> roles = new HashMap<>();
            for (Users account : usersRepository.findAllWithPermissions()) {
                if (account.getId_person() != null) {
                    roles.put(account.getId_person(), roleOf(account));
                }
            }
            people.forEach(person -> person.setRole(roles.get(person.getId())));
        }
        return people;
    }

    public User findById(UUID id) {
        currentUser.requirePrivileged();
        logger.info("Procurando um usuário");
        User person = repository.findById(id)
                .orElseThrow(() -> new UserNotFoundException(id));
        person.setRole(roleOf(usersRepository.findByIdPerson(id)));
        return person;
    }

    /**
     * Creates the person and their login account. The account gets the requested
     * role, or USER when none is given. Only an admin may hand out a higher role or
     * put someone in a queue.
     */
    public User createUser(User user) {
        currentUser.requirePrivileged();
        try {

            logger.info("Criando o usuário");

            String role = Roles.normalize(user.getRole());
            List<UUID> departmentIds = user.getDepartmentIds();
            if (!Roles.COMMON_USER.equals(role) || (departmentIds != null && !departmentIds.isEmpty())) {
                currentUser.requireAdmin();
            }

            // The login name is the person's name, and users.user_name is unique
            if (usersRepository.existsByUserName(user.getName())) {
                throw new ConflictException("Já existe um usuário com o nome " + user.getName());
            }

            String active = normalizeActive(user.getActive() != null ? user.getActive() : ACTIVE);
            user.setActive(active);

            String encodedPassword = passwordEncoder.encode(user.getPassword());

            // Login reads the account's password; the person keeps no copy
            user.setPassword(null);

            if (departmentIds != null) {
                user.setDepartments(resolveDepartments(departmentIds));
            }
            Permission permission = permissionFor(role);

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

            securityUser.setPermissions(new ArrayList<>(List.of(permission)));

            usersRepository.save(securityUser);

            savedperson.setRole(role);
            if (savedperson.getDepartments() != null && !savedperson.getDepartments().isEmpty()) {
                // The open tasks of their queues reach them from the start
                assignmentService.syncPerson(savedperson);
            }

            return savedperson;

        } catch (Exception e) {

            logger.severe("ERRO: " + e.getMessage());

            e.printStackTrace();

            throw e;
        }
    }

    /**
     * Changes only what the request sends. A new role or a new set of queues needs an
     * admin; changing someone's queues hands them, or takes away, those queues' tasks.
     */
    public User updateUser(UUID id, User updateData) {
        currentUser.requirePrivileged();
        logger.info("Atualizando um usário");
        var entity = repository.findById(id)
                .orElseThrow(() -> new UserNotFoundException(id));

        // Login reads the password and the enabled flag from the account, not
        // from the person, so both changes have to land there
        Users account = usersRepository.findByIdPerson(id);

        // Sending back the role or queues a person already has is not a change
        String newRole = updateData.getRole() == null ? null : Roles.normalize(updateData.getRole());
        boolean roleChanges = newRole != null && account != null && !newRole.equals(roleOf(account));
        Set<Department> newQueues = updateData.getDepartmentIds() == null
                ? null
                : resolveDepartments(updateData.getDepartmentIds());
        boolean queuesChange = newQueues != null && !idsOf(newQueues).equals(idsOf(entity.getDepartments()));
        if (roleChanges || queuesChange) {
            currentUser.requireAdmin();
        }

        if (updateData.getName() != null)
            entity.setName(updateData.getName());
        if (updateData.getPassword() != null && !updateData.getPassword().isBlank() && account != null)
            account.setPassword(passwordEncoder.encode(updateData.getPassword()));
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
        if (roleChanges)
            account.setPermissions(new ArrayList<>(List.of(permissionFor(newRole))));
        if (queuesChange)
            entity.setDepartments(newQueues);

        if (account != null)
            usersRepository.save(account);
        else
            logger.warning("Pessoa " + id + " não tem conta de acesso vinculada");

        User saved = repository.save(entity);
        if (queuesChange)
            assignmentService.syncPerson(saved);
        saved.setRole(roleOf(account));
        return saved;
    }

    public void deleteUser(UUID id) {
        currentUser.requirePrivileged();
        var entity = repository.findById(id)
                .orElseThrow(() -> new UserNotFoundException(id));

        // Tasks assigned directly to them are unassigned, and their progress removed
        assignmentService.removePerson(id);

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

    /** The stored permission for [role], accepting either spelling of the common user. */
    private Permission permissionFor(String role) {
        Permission permission = permissionRepository.findByDescription(role);
        if (permission == null && Roles.COMMON_USER.equals(role)) {
            permission = permissionRepository.findByDescription(Roles.COMMON_USER_FIXED);
        }
        if (permission == null) {
            throw new BusinessException("O perfil " + role + " não está cadastrado.");
        }
        return permission;
    }

    /** [account]'s highest role, or null without an account. */
    private static String roleOf(Users account) {
        if (account == null || account.getPermissions() == null) {
            return null;
        }
        return CurrentUserService.highestRole(account.getRoles());
    }

    private Set<Department> resolveDepartments(List<UUID> ids) {
        Set<UUID> wanted = ids.stream().filter(Objects::nonNull).collect(Collectors.toSet());
        if (wanted.isEmpty()) {
            return new HashSet<>();
        }
        Set<Department> found = new HashSet<>(departmentRepository.findAllById(wanted));
        if (found.size() != wanted.size()) {
            throw new BusinessException("Uma das filas selecionadas não existe mais.");
        }
        return found;
    }

    private static Set<UUID> idsOf(Set<Department> departments) {
        if (departments == null) {
            return Set.of();
        }
        return departments.stream().map(Department::getId).collect(Collectors.toSet());
    }
}
