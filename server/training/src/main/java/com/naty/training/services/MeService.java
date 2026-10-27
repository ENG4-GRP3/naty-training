package com.naty.training.services;

import java.util.logging.Logger;
import java.util.regex.Pattern;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.naty.training.dto.ChangePasswordRequest;
import com.naty.training.dto.MeResponse;
import com.naty.training.dto.UpdateMeRequest;
import com.naty.training.exception.BusinessException;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

/** The signed-in user's own profile and password. */
@Service
public class MeService {

    static final int MIN_PASSWORD_LENGTH = 8;

    // Same checks as the web user form (add-user-modal.tsx)
    private static final Pattern EMAIL = Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]{2,}$");

    @Autowired
    private CurrentUserService currentUser;

    @Autowired
    private UserRepository repository;

    @Autowired
    private UsersRepository usersRepository;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private final Logger logger = Logger.getLogger(MeService.class.getName());

    public MeResponse getMe() {
        Users account = currentUser.account();
        return MeResponse.from(account, currentUser.person(account));
    }

    /**
     * Changes the display name, email and phone. The login name stays as it
     * is, so the user keeps signing in the same way and their tokens stay valid.
     */
    public MeResponse updateMe(UpdateMeRequest request) {
        logger.info("Atualizando o próprio perfil");

        Users account = currentUser.account();
        User person = currentUser.person(account);

        if (request.name() != null) {
            if (request.name().isBlank()) {
                throw new BusinessException("O nome não pode ficar vazio");
            }
            person.setName(request.name().trim());
        }
        if (request.email() != null)
            person.setEmail(normalizeEmail(request.email()));
        if (request.phone() != null)
            person.setPhone(normalizePhone(request.phone()));

        return MeResponse.from(account, repository.save(person));
    }

    /**
     * Replaces the password after checking the current one. A wrong current
     * password is a 400, never a 401: clients take a 401 to mean the session
     * expired and would try to renew it.
     */
    public void changePassword(ChangePasswordRequest request) {
        logger.info("Alterando a própria senha");

        if (request == null || isBlank(request.currentPassword()) || isBlank(request.newPassword())) {
            throw new BusinessException("Informe a senha atual e a nova senha");
        }
        if (request.newPassword().length() < MIN_PASSWORD_LENGTH) {
            throw new BusinessException(
                    "A nova senha deve ter pelo menos " + MIN_PASSWORD_LENGTH + " caracteres");
        }

        Users account = currentUser.account();
        if (!passwordEncoder.matches(request.currentPassword(), account.getPassword())) {
            throw new BusinessException("Senha atual incorreta");
        }
        if (passwordEncoder.matches(request.newPassword(), account.getPassword())) {
            throw new BusinessException("A nova senha deve ser diferente da atual");
        }

        account.setPassword(passwordEncoder.encode(request.newPassword()));
        usersRepository.save(account);
    }

    /** Lower-cased like the web form does; an empty value clears the email. */
    static String normalizeEmail(String email) {
        String trimmed = email.trim().toLowerCase();
        if (trimmed.isEmpty())
            return null;
        if (!EMAIL.matcher(trimmed).matches()) {
            throw new BusinessException("Informe um email válido");
        }
        return trimmed;
    }

    /** Digits only, with area code, as the web form stores it; empty clears it. */
    static String normalizePhone(String phone) {
        String digits = phone.replaceAll("\\D", "");
        if (digits.isEmpty())
            return null;
        if (digits.length() != 10 && digits.length() != 11) {
            throw new BusinessException("Informe um telefone válido com DDD");
        }
        return digits;
    }

    private static boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
