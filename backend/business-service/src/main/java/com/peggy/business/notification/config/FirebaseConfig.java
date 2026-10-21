package com.peggy.business.notification.config;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;

import java.io.InputStream;
import java.util.Optional;

@Slf4j
@Configuration
@RequiredArgsConstructor
public class FirebaseConfig {

	private final FirebaseProperties firebaseProperties;
	private final ResourceLoader resourceLoader;

	@Bean
	public Optional<FirebaseApp> firebaseApp() {
		if (!firebaseProperties.isEnabled()) {
			log.info("Firebase Cloud Messaging is disabled by configuration (peggy.firebase.enabled=false)");
			return Optional.empty();
		}

		String path = firebaseProperties.getCredentialsPath();
		if (path == null || path.isBlank()) {
			log.warn("Firebase is enabled but credentialsPath is not configured. Push notifications will run in mock mode.");
			return Optional.empty();
		}

		try {
			Resource resource = resourceLoader.getResource(path);
			if (!resource.exists()) {
				log.warn("Firebase credentials resource '{}' does not exist. Push notifications will run in mock mode.", path);
				return Optional.empty();
			}

			try (InputStream is = resource.getInputStream()) {
				FirebaseOptions.Builder optionsBuilder = FirebaseOptions.builder()
						.setCredentials(GoogleCredentials.fromStream(is));

				if (firebaseProperties.getProjectId() != null && !firebaseProperties.getProjectId().isBlank()) {
					optionsBuilder.setProjectId(firebaseProperties.getProjectId());
				}

				if (FirebaseApp.getApps().isEmpty()) {
					FirebaseApp app = FirebaseApp.initializeApp(optionsBuilder.build());
					log.info("FirebaseApp initialized successfully: {}", app.getName());
					return Optional.of(app);
				} else {
					return Optional.of(FirebaseApp.getInstance());
				}
			}
		} catch (Exception e) {
			log.error("Failed to initialize FirebaseApp from {}: {}. Push notifications will run in mock mode.", path, e.getMessage());
			return Optional.empty();
		}
	}

	@Bean
	public Optional<FirebaseMessaging> firebaseMessaging(Optional<FirebaseApp> firebaseApp) {
		return firebaseApp.map(FirebaseMessaging::getInstance);
	}
}
