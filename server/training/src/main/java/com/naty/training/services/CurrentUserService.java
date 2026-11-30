package com.naty.training.services;

import java.util.Collection;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;

import com.naty.training.exception.ForbiddenException;
import com.naty.training.exception.UserNotFoundException;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;
import com.naty.training.security.Roles;

/**
 * Who is making the request: the login account the JWT names, and the person
 * (profile) linked to it. Since V20 every account has exactly one person.
 */
@Service
public class CurrentUserService {

    @Autowired
    private UsersRepository usersRepository;

    @Autowired
    private UserRepository userRepository;

    /** The caller's login account, freshly loaded so it can be changed and saved. */
    public Users account() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated() || auth instanceof AnonymousAuthenticationToken) {
            throw new ForbiddenException("Sessão inválida");
        }

        Users account = usersRepository.findByUsername(auth.getName());
        if (account == null) {
            throw new UserNotFoundException();
        }
        return account;
    }

    /** The profile linked to [account]. */
    public User person(Users account) {
        return userRepository.findById(account.getId_person())
                .orElseThrow(() -> new UserNotFoundException(account.getId_person()));
    }

    /** The caller's profile. */
    public User person() {
        return person(account());
    }

    /** The caller's account, if they are an ADMIN; otherwise a 403. */
    public Users requireAdmin() {
        Users account = account();
        if (!Roles.isAdmin(account.getRoles())) {
            throw new ForbiddenException("Apenas administradores podem fazer isso.");
        }
        return account;
    }

    /** The caller's account, if they are an ADMIN or a SUPERVISOR; otherwise a 403. */
    public Users requirePrivileged() {
        Users account = account();
        if (!Roles.isPrivileged(account.getRoles())) {
            throw new ForbiddenException("Apenas administradores e supervisores têm acesso a isso.");
        }
        return account;
    }

    /** The most privileged of [roles]: ADMIN, then SUPERVISOR, then anything else. */
    public static String highestRole(Collection<String> roles) {
        if (roles.contains(Roles.ADMIN))
            return Roles.ADMIN;
        if (roles.contains(Roles.SUPERVISOR))
            return Roles.SUPERVISOR;
        return roles.isEmpty() ? null : roles.iterator().next();
    }
}
