package com.naty.training.controllers;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.naty.training.dto.ChangePasswordRequest;
import com.naty.training.dto.MeResponse;
import com.naty.training.dto.UpdateMeRequest;
import com.naty.training.services.MeService;

/**
 * The signed-in user's own profile. Any authenticated user may call it; it
 * only ever touches the caller's data.
 */
@RestController
@RequestMapping("/user/me")
public class MeController {

    @Autowired
    private MeService service;

    @GetMapping
    public MeResponse getMe() {
        return service.getMe();
    }

    @PutMapping
    public MeResponse updateMe(@RequestBody UpdateMeRequest request) {
        return service.updateMe(request);
    }

    @PutMapping("/password")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void changePassword(@RequestBody ChangePasswordRequest request) {
        service.changePassword(request);
    }
}
