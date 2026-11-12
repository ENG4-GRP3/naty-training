package com.naty.training.repository;

import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.naty.training.models.Users;

@Repository
public interface UsersRepository extends JpaRepository<Users, Long> {

    @Query("SELECT u FROM Users u JOIN FETCH u.permissions WHERE u.userName =:userName")
    Users findByUsername(@Param("userName") String userName);

    boolean existsByUserName(String userName);

    // `id_person` has an underscore, which derived queries read as a path separator
    @Query("SELECT u FROM Users u WHERE u.id_person = :idPerson")
    Users findByIdPerson(@Param("idPerson") UUID idPerson);

    Users findByGoogleSubject(String googleSubject);

    @Query("""
            SELECT u FROM Users u
            WHERE u.id_person IN (
                SELECT p.id FROM User p WHERE LOWER(p.email) = LOWER(:email)
            )
            """)
    List<Users> findByPersonEmail(@Param("email") String email);

    /** Every account with its permissions in one query, to show each person's role. */
    @Query("SELECT DISTINCT u FROM Users u LEFT JOIN FETCH u.permissions")
    List<Users> findAllWithPermissions();

}
