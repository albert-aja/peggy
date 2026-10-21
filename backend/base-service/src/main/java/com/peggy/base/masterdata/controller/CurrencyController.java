package com.peggy.base.masterdata.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.CurrencyConverter;
import com.peggy.base.masterdata.dto.CurrencyDTO;
import com.peggy.base.masterdata.entity.Currency;
import com.peggy.base.masterdata.service.CurrencyService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/masterdata/currencies", "/api/currencies"})
@RequiredArgsConstructor
public class CurrencyController {

	private final CurrencyService currencyService;
	private final CurrencyConverter currencyConverter;

	@GetMapping
	public BaseResponse<List<CurrencyDTO>> list() {
		return BaseResponse.ok(currencyService.list().stream().map(currencyConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<CurrencyDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(currencyConverter.toDto(require(id)));
	}

	@PostMapping
	public BaseResponse<CurrencyDTO> create(@Valid @RequestBody CurrencyDTO dto) {
		dto.setId(null);
		Currency entity = currencyConverter.toEntity(dto);
		currencyService.save(entity);
		return BaseResponse.ok(currencyConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<CurrencyDTO> update(@PathVariable Long id, @Valid @RequestBody CurrencyDTO dto) {
		require(id);
		dto.setId(id);
		Currency entity = currencyConverter.toEntity(dto);
		currencyService.updateById(entity);
		return BaseResponse.ok(currencyConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		require(id);
		currencyService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Currency require(Long id) {
		Currency entity = currencyService.getById(id);
		if (entity == null) {
			throw new BusinessException("CURRENCY_NOT_FOUND", "Currency not found: " + id);
		}
		return entity;
	}
}
