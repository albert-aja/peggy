package com.peggy.business.notification.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

@Data
@Component
@ConfigurationProperties(prefix = "peggy.firebase")
public class FirebaseProperties {

	/**
	 * Whether Firebase Cloud Messaging push delivery is enabled.
	 * Defaults to false if no service account credential is configured.
	 */
	private boolean enabled = false;

	/**
	 * File system path or classpath reference to the Firebase service account JSON.
	 * e.g., "classpath:firebase/service-account.json" or "/etc/peggy/firebase.json"
	 */
	private String credentialsPath;

	/**
	 * Optional Google Cloud / Firebase Project ID.
	 */
	private String projectId;
}
