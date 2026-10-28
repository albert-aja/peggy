package com.peggy.base.modular.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.math.BigDecimal;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AppModuleDTO {

	private Long id;
	private String idKey; // Maps to mobile module ID (e.g. money_management, financial_news)
	private String name;
	private String description;
	private String category;
	private Boolean isCore;
	private Boolean defaultEnabled;
	private Boolean available;
	private Boolean userEnabled;
	private String targetAudience;
	private String minAppVersion;
	private String clientPlatforms;
	private List<String> dependencies;
	private BigDecimal estimatedSizeMb;
}
