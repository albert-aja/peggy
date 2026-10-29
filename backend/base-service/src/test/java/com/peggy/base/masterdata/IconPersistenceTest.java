package com.peggy.base.masterdata;

import com.peggy.base.masterdata.controller.CategoryController;
import com.peggy.base.masterdata.controller.InstitutionController;
import com.peggy.base.masterdata.converter.CategoryConverter;
import com.peggy.base.masterdata.converter.InstitutionConverter;
import com.peggy.base.masterdata.dto.CategoryDTO;
import com.peggy.base.masterdata.dto.InstitutionDTO;
import com.peggy.base.masterdata.entity.Category;
import com.peggy.base.masterdata.entity.Institution;
import com.peggy.base.masterdata.service.CategoryService;
import com.peggy.base.masterdata.service.InstitutionService;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class IconPersistenceTest {
    private static final String SVG = "<svg viewBox='0 0 48 48' onload='bad()'><script>bad()</script><circle r='10'/></svg>";

    @Test void categoryCreateAndUpdateSanitizeBeforeConversionOrWrite() {
        var service = mock(CategoryService.class);
        var converter = mock(CategoryConverter.class);
        var revisionService = mock(com.peggy.base.masterdata.service.MasterDataRevisionService.class);
        var controller = new CategoryController(service, converter, revisionService);
        when(converter.toEntity(any())).thenAnswer(call -> {
            CategoryDTO dto = call.getArgument(0);
            assertTrue(dto.getSvgPath().contains("viewBox=\"0 0 24 24\""));
            assertFalse(dto.getSvgPath().contains("bad"));
            return new Category();
        });
        var dto = new CategoryDTO();
        dto.setSvgPath(SVG);
        controller.create(dto, "test_admin");
        verify(service).save(any(Category.class));
        when(service.getById(1L)).thenReturn(new Category());
        dto.setSvgPath(SVG);
        controller.update(1L, dto, "test_admin");
        verify(service).updateById(any(Category.class));
    }

    @Test void institutionCreateAndUpdateSanitizeBeforeWriteAndAllowClear() {
        var service = mock(InstitutionService.class);
        var converter = mock(InstitutionConverter.class);
        var revisionService = mock(com.peggy.base.masterdata.service.MasterDataRevisionService.class);
        var controller = new InstitutionController(service, converter, revisionService);
        when(converter.toEntity(any())).thenAnswer(call -> {
            InstitutionDTO dto = call.getArgument(0);
            assertTrue(dto.getIconLogo().isEmpty() || dto.getIconLogo().contains("viewBox=\"0 0 24 24\""));
            assertFalse(dto.getIconLogo().contains("bad"));
            return new Institution();
        });
        var dto = new InstitutionDTO();
        dto.setIconLogo(SVG);
        controller.create(dto, "test_admin");
        verify(service).save(any(Institution.class));
        when(service.getById(1L)).thenReturn(new Institution());
        dto.setIconLogo("");
        controller.update(1L, dto, "test_admin");
        verify(service).updateById(any(Institution.class));
    }

    @Test void invalidSvgNeverReachesPersistence() {
        var service = mock(CategoryService.class);
        var converter = mock(CategoryConverter.class);
        var revisionService = mock(com.peggy.base.masterdata.service.MasterDataRevisionService.class);
        var dto = new CategoryDTO();
        dto.setSvgPath("<svg viewBox='0 0 24 24'><script/></svg>");
        assertThrows(com.peggy.base.common.exception.BusinessException.class,
                () -> new CategoryController(service, converter, revisionService).create(dto, "test_admin"));
        verifyNoInteractions(service, converter);
    }
}
