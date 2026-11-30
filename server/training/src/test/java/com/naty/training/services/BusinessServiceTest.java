package com.naty.training.services;

import com.naty.training.exception.BusinessNotFoundException;
import com.naty.training.exception.ForbiddenException;
import com.naty.training.models.Business;
import com.naty.training.repository.BusinessRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.beans.factory.annotation.Autowired;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

public class BusinessServiceTest {

    @Mock
    private BusinessRepository repository;

    @Mock
    private CurrentUserService currentUser;

    @Autowired
    @InjectMocks
    private BusinessService service;

    private Business testBusiness;
    private UUID testUuid;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.initMocks(this);

        // Initialize test data
        testUuid = UUID.randomUUID();
        testBusiness = new Business();
        testBusiness.setId(testUuid);
        testBusiness.setName("Naty");
        testBusiness.setCnpj("11111111111111");
        testBusiness.setPhone("1111111111");
        testBusiness.setEmail("naty@test.com");
        testBusiness.setAddress("natyTest, 123");
        testBusiness.setCep("11111111");
        testBusiness.setCreatedAt(LocalDateTime.now());
        testBusiness.setSituation("ativo");
    }

    @Test
    public void testCreateBusinessSuccess() {
        Business newBusiness = new Business();
        newBusiness.setName("Business");
        newBusiness.setCnpj("11111111111112");
        newBusiness.setPhone("1111111112");
        newBusiness.setEmail("test@business.com");
        newBusiness.setAddress("Test, 123");
        newBusiness.setSituation("ativo");

        when(repository.save(any(Business.class))).thenReturn(newBusiness);

        Business createdBusiness = service.createBusiness(newBusiness);

        assertNotNull(createdBusiness);
        assertEquals("Business", createdBusiness.getName());
        assertEquals("11111111111112", createdBusiness.getCnpj());
        verify(repository, times(1)).save(any(Business.class));
    }

    @Test
    public void testFindByIdSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testBusiness));

        Business foundBusiness = service.findById(testUuid);

        assertNotNull(foundBusiness);
        assertEquals(testUuid, foundBusiness.getId());
        assertEquals("Naty", foundBusiness.getName());
    }

    @Test
    public void testFindByIdNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(BusinessNotFoundException.class, () -> {
            service.findById(nonExistentId);
        });
    }

    @Test
    public void testFindAllSuccess() {
        Business business2 = new Business();
        business2.setId(UUID.randomUUID());
        business2.setName("Business2");
        business2.setCnpj("11111111000111");
        business2.setSituation("ativo");

        List<Business> businessList = Arrays.asList(testBusiness, business2);
        when(repository.findAll()).thenReturn(businessList);

        List<Business> allBusinesses = service.findAll();

        assertNotNull(allBusinesses);
        assertEquals(2, allBusinesses.size());
        assertEquals("Naty", allBusinesses.get(0).getName());
        assertEquals("Business2", allBusinesses.get(1).getName());
    }

    @Test
    public void testUpdateBusinessName() {
        Business updatedData = new Business();
        updatedData.setName("Updated");

        when(repository.findById(testUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Business.class))).thenReturn(testBusiness);

        Business result = service.updateBusiness(testUuid, updatedData);

        assertNotNull(result);
        assertEquals("Updated", result.getName());
    }

    @Test
    public void testUpdateBusinessNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        Business updatedData = new Business();
        updatedData.setName("Updated Company");

        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(BusinessNotFoundException.class, () -> {
            service.updateBusiness(nonExistentId, updatedData);
        });
    }

    @Test
    public void testDeleteBusinessSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testBusiness));
        doNothing().when(repository).delete(any(Business.class));

        service.deleteBusiness(testUuid);
    }

    @Test
    public void testDeleteBusinessNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(BusinessNotFoundException.class, () -> {
            service.deleteBusiness(nonExistentId);
        });
    }

    @Test
    public void testUpdateBusinessWithNullFields() {
        Business business = new Business();
        business.setId(testUuid);
        business.setName("Business");
        business.setCnpj("12345678000100");
        business.setPhone("1133334444");
        business.setEmail("business@email.com");
        business.setAddress("Test");
        business.setSituation("ativo");

        Business updatedData = new Business();

        when(repository.findById(testUuid)).thenReturn(Optional.of(business));
        when(repository.save(any(Business.class))).thenReturn(business);

        Business result = service.updateBusiness(testUuid, updatedData);

        assertNotNull(result);
        assertEquals("Business", result.getName());
    }

    @Test
    @DisplayName("A USER neither sees nor manages companies")
    public void testEverythingNeedsPrivilege() {
        when(currentUser.requirePrivileged()).thenThrow(new ForbiddenException("Sem acesso."));

        assertThrows(ForbiddenException.class, () -> service.findAll());
        assertThrows(ForbiddenException.class, () -> service.findById(testUuid));
        assertThrows(ForbiddenException.class, () -> service.createBusiness(testBusiness));
        assertThrows(ForbiddenException.class, () -> service.updateBusiness(testUuid, testBusiness));
        assertThrows(ForbiddenException.class, () -> service.deleteBusiness(testUuid));
        verifyNoInteractions(repository);
    }
}
