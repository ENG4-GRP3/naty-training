package com.naty.training.services;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

import com.naty.training.repository.UsersRepository;

@Service
public class UsersService implements UserDetailsService {

    @Autowired
    private UsersRepository repository;

    public UsersService(UsersRepository repository) {
        this.repository = repository;
    }

    @Override
    public UserDetails loadUserByUsername(String username) throws UsernameNotFoundException {
        var user = repository.findByUsername(username);

        if (user != null) {
            System.out.println("USER: " + user.getUsername());
            System.out.println("PERMISSIONS: " + user.getPermissions());
            System.out.println("AUTHORITIES: " + user.getAuthorities());
            user.getPermissions().forEach(p -> System.out.println("PERMISSION DESCRIPTION: " + p.getDescription()));

            return user;
        } else {
            throw new UsernameNotFoundException("Username " + username + " not found!");
        }
    }

}
