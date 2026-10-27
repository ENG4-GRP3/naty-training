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

    /** The most privileged of [roles]: ADMIN, then SUPERVISOR, then anything else. */
    public static String highestRole(Collection<String> roles) {
        if (roles.contains("ADMIN"))
            return "ADMIN";
        if (roles.contains("SUPERVISOR"))
            return "SUPERVISOR";
        return roles.isEmpty() ? null : roles.iterator().next();
    }
}
