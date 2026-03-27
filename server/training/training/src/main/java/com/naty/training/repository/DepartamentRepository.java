package com.naty.training.repository;

import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.naty.training.models.Departament;

@Repository
public interface DepartamentRepository extends JpaRepository<Departament, UUID> {
}
