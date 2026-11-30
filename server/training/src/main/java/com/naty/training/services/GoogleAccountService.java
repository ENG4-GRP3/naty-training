package com.naty.training.services;

import java.util.List;
import java.util.UUID;

import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.naty.training.models.Permission;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.PermissionRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

@Service
public class GoogleAccountService {

    private static final String ACTIVE = "ativo";
    private static final String DEFAULT_ROLE = "COMMMON_USER";

    private final UserRepository userRepository;
    private final UsersRepository usersRepository;
    private final PermissionRepository permissionRepository;
    private final PasswordEncoder passwordEncoder;

    public GoogleAccountService(
            UserRepository userRepository,
            UsersRepository usersRepository,
            PermissionRepository permissionRepository,
            PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.usersRepository = usersRepository;
        this.permissionRepository = permissionRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional
    public Users findOrCreate(String email, String name, String googleSubject) {
        Users account = usersRepository.findByGoogleSubject(googleSubject);
        if (account != null) {
            return account;
        }

        List<Users> accountsWithEmail = usersRepository.findByPersonEmail(email);
        if (accountsWithEmail.size() > 1) {
            throw new BadCredentialsException("Email is linked to multiple user accounts");
        }
        if (accountsWithEmail.size() == 1) {
            account = accountsWithEmail.get(0);
            if (account.getGoogleSubject() != null) {
                throw new BadCredentialsException("Google account is already linked to another user");
            }
            account.setGoogleSubject(googleSubject);
            return usersRepository.save(account);
        }

        if (usersRepository.existsByUserName(email)) {
            throw new BadCredentialsException("Email is already used by another login");
        }

        Permission userRole = permissionRepository.findByDescription(DEFAULT_ROLE);
        if (userRole == null) {
            throw new IllegalStateException("Default USER permission is not configured");
        }

        User person = new User();
        person.setName(name);
        person.setEmail(email);
        person.setActive(ACTIVE);
        User savedPerson = userRepository.save(person);

        Users newAccount = new Users();
        newAccount.setUserName(email);
        newAccount.setPassword(passwordEncoder.encode(UUID.randomUUID().toString()));
        newAccount.setAccountNonExpired(true);
        newAccount.setAccountNonLocked(true);
        newAccount.setCredentialsNonExpired(true);
        newAccount.setEnabled(true);
        newAccount.setId_person(savedPerson.getId());
        newAccount.setPermissions(List.of(userRole));
        newAccount.setGoogleSubject(googleSubject);

        return usersRepository.save(newAccount);
    }
}
