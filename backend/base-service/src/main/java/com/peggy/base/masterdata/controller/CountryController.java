package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.CountryConverter;
import com.peggy.base.masterdata.dto.CountryDTO;
import com.peggy.base.masterdata.entity.Country;
import com.peggy.base.masterdata.service.CountryService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/countries", "/api/countries"})
@RequiredArgsConstructor
public class CountryController {

	private final CountryService countryService;
	private final CountryConverter countryConverter;

	@GetMapping
	public BaseResponse<List<CountryDTO>> list() {
		return BaseResponse.ok(countryService.list().stream().map(countryConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<CountryDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(countryConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<CountryDTO> create(@Valid @RequestBody CountryDTO dto) {
		dto.setId(null);
		Country entity = countryConverter.toEntity(dto);
		countryService.save(entity);
		return BaseResponse.ok(countryConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<CountryDTO> update(@PathVariable Long id, @Valid @RequestBody CountryDTO dto) {
		require(id);
		dto.setId(id);
		Country entity = countryConverter.toEntity(dto);
		countryService.updateById(entity);
		return BaseResponse.ok(countryConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		countryService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Country require(Long id) {
		Country entity = countryService.getById(id);
		if (entity == null) {
			throw new BusinessException("COUNTRY_NOT_FOUND", "Country not found: " + id);
		}
		return entity;
	}
}
