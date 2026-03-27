package com.naty.training.repository;

import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.naty.training.models.Business;

@Repository
public interface BusinessRepository extends JpaRepository<Business, UUID> {
}
