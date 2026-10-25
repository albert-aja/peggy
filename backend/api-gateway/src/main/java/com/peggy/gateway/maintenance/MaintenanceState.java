package com.peggy.gateway.maintenance;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonInclude;

import java.io.Serializable;
import java.util.Objects;

/**
 * State and configuration for Global Gateway Scheduled Maintenance Mode.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
@JsonInclude(JsonInclude.Include.NON_NULL)
public class MaintenanceState implements Serializable {

	private static final long serialVersionUID = 1L;

	public static final String DEFAULT_TITLE = "Scheduled System Maintenance";
	public static final String DEFAULT_BANNER = "Peggy mobile services are temporarily offline for scheduled system upgrades. Core services will resume shortly. We apologize for any inconvenience.";

	private boolean enabled;
	private String title;
	private String bannerMessage;
	private Long startTime;         // Epoch millis
	private Long estimatedEndTime;  // Epoch millis
	private long updatedAt;
	private String updatedBy;

	public MaintenanceState() {
		this.enabled = false;
		this.title = DEFAULT_TITLE;
		this.bannerMessage = DEFAULT_BANNER;
		this.updatedAt = System.currentTimeMillis();
		this.updatedBy = "SYSTEM";
	}

	public MaintenanceState(boolean enabled, String title, String bannerMessage, Long startTime, Long estimatedEndTime, String updatedBy) {
		this.enabled = enabled;
		this.title = (title != null && !title.isBlank()) ? title : DEFAULT_TITLE;
		this.bannerMessage = (bannerMessage != null && !bannerMessage.isBlank()) ? bannerMessage : DEFAULT_BANNER;
		this.startTime = startTime;
		this.estimatedEndTime = estimatedEndTime;
		this.updatedAt = System.currentTimeMillis();
		this.updatedBy = (updatedBy != null && !updatedBy.isBlank()) ? updatedBy : "ADMIN";
	}

	public static MaintenanceState defaultActive(String customBanner, String customTitle, Long estimatedEndTime, String updatedBy) {
		return new MaintenanceState(
				true,
				(customTitle != null && !customTitle.isBlank()) ? customTitle : DEFAULT_TITLE,
				(customBanner != null && !customBanner.isBlank()) ? customBanner : DEFAULT_BANNER,
				System.currentTimeMillis(),
				estimatedEndTime,
				updatedBy
		);
	}

	public boolean isEnabled() {
		return enabled;
	}

	public void setEnabled(boolean enabled) {
		this.enabled = enabled;
	}

	public String getTitle() {
		return title;
	}

	public void setTitle(String title) {
		this.title = title;
	}

	public String getBannerMessage() {
		return bannerMessage;
	}

	public void setBannerMessage(String bannerMessage) {
		this.bannerMessage = bannerMessage;
	}

	public Long getStartTime() {
		return startTime;
	}

	public void setStartTime(Long startTime) {
		this.startTime = startTime;
	}

	public Long getEstimatedEndTime() {
		return estimatedEndTime;
	}

	public void setEstimatedEndTime(Long estimatedEndTime) {
		this.estimatedEndTime = estimatedEndTime;
	}

	public long getUpdatedAt() {
		return updatedAt;
	}

	public void setUpdatedAt(long updatedAt) {
		this.updatedAt = updatedAt;
	}

	public String getUpdatedBy() {
		return updatedBy;
	}

	public void setUpdatedBy(String updatedBy) {
		this.updatedBy = updatedBy;
	}

	@Override
	public boolean equals(Object o) {
		if (this == o) return true;
		if (o == null || getClass() != o.getClass()) return false;
		MaintenanceState that = (MaintenanceState) o;
		return enabled == that.enabled &&
				updatedAt == that.updatedAt &&
				Objects.equals(title, that.title) &&
				Objects.equals(bannerMessage, that.bannerMessage) &&
				Objects.equals(startTime, that.startTime) &&
				Objects.equals(estimatedEndTime, that.estimatedEndTime) &&
				Objects.equals(updatedBy, that.updatedBy);
	}

	@Override
	public int hashCode() {
		return Objects.hash(enabled, title, bannerMessage, startTime, estimatedEndTime, updatedAt, updatedBy);
	}

	@Override
	public String toString() {
		return "MaintenanceState{" +
				"enabled=" + enabled +
				", title='" + title + '\'' +
				", bannerMessage='" + bannerMessage + '\'' +
				", startTime=" + startTime +
				", estimatedEndTime=" + estimatedEndTime +
				", updatedAt=" + updatedAt +
				", updatedBy='" + updatedBy + '\'' +
				'}';
	}
}
