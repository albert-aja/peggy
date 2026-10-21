package com.peggy.base.masterdata;

import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.masterdata.client.BusinessPocketClient;
import com.peggy.base.masterdata.entity.PendingPocketIntent;
import com.peggy.base.masterdata.mapper.PendingPocketIntentMapper;
import com.peggy.base.masterdata.service.PendingPocketIntentService;
import com.peggy.shared.dto.BaseResponse;
import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.HashMap;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PendingPocketIntentServiceTest {

	@BeforeAll
	static void initTableInfo() {
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), PendingPocketIntent.class);
	}

	@Mock
	private PendingPocketIntentMapper intentMapper;

	@Mock
	private BusinessPocketClient businessPocketClient;

	@Spy
	private ObjectMapper objectMapper = new ObjectMapper();

	@InjectMocks
	private PendingPocketIntentService intentService;

	@BeforeEach
	void setUp() {
		ReflectionTestUtils.setField(intentService, "businessPocketClient", businessPocketClient);
	}

	@Test
	@DisplayName("createIntent persists intent with WAITING status, payload and idempotency key")
	void testCreateIntent() {
		Map<String, Object> payload = Map.of("name", "Holiday Fund", "currency", "IDR");
		PendingPocketIntent created = intentService.createIntent("req-123", "user-456", payload);

		assertThat(created).isNotNull();
		assertThat(created.getRequestId()).isEqualTo("req-123");
		assertThat(created.getRequesterId()).isEqualTo("user-456");
		assertThat(created.getStatus()).isEqualTo("WAITING");
		assertThat(created.getIdempotencyKey()).isNotBlank();
		assertThat(created.getPocketPayload()).contains("Holiday Fund");

		verify(intentMapper, times(1)).insert(any(PendingPocketIntent.class));
	}

	@Test
	@DisplayName("processIntent is strictly idempotent - skips if already COMPLETED")
	void testProcessIntentAlreadyCompleted() {
		PendingPocketIntent completedIntent = new PendingPocketIntent();
		completedIntent.setId("intent-1");
		completedIntent.setStatus("COMPLETED");
		completedIntent.setCreatedPocketId("pocket-999");

		boolean result = intentService.processIntent(completedIntent, 50L);

		assertThat(result).isTrue();
		verifyNoInteractions(businessPocketClient);
		verify(intentMapper, never()).update(any(), any());
	}

	@Test
	@DisplayName("processIntent skips execution if concurrent worker acquired lock first")
	void testProcessIntentConcurrencyConflict() {
		PendingPocketIntent intent = new PendingPocketIntent();
		intent.setId("intent-1");
		intent.setStatus("WAITING");

		// Simulate another worker updated it first (updated count == 0)
		when(intentMapper.update(any(), any())).thenReturn(0);

		boolean result = intentService.processIntent(intent, 50L);

		assertThat(result).isFalse();
		verifyNoInteractions(businessPocketClient);
	}

	@Test
	@DisplayName("processIntent successfully creates pocket and marks intent COMPLETED")
	void testProcessIntentSuccess() {
		PendingPocketIntent intent = new PendingPocketIntent();
		intent.setId("intent-1");
		intent.setRequesterId("user-1");
		intent.setStatus("WAITING");
		intent.setPocketPayload("{\"name\":\"Emergency Savings\",\"currency\":\"IDR\"}");

		when(intentMapper.update(any(), any())).thenReturn(1);

		BaseResponse<Map<String, Object>> response = new BaseResponse<>();
		Map<String, Object> pocketData = new HashMap<>();
		pocketData.put("id", "pocket-new-123");
		response.setData(pocketData);

		when(businessPocketClient.createPocket(eq("user-1"), any())).thenReturn(response);

		boolean success = intentService.processIntent(intent, 50L);

		assertThat(success).isTrue();
		assertThat(intent.getStatus()).isEqualTo("COMPLETED");
		assertThat(intent.getCreatedPocketId()).isEqualTo("pocket-new-123");
		assertThat(intent.getErrorMessage()).isNull();

		verify(intentMapper, times(1)).updateById(intent);
	}

	@Test
	@DisplayName("processIntent records failure message and status FAILED when pocket creation errors")
	void testProcessIntentFailureHandling() {
		PendingPocketIntent intent = new PendingPocketIntent();
		intent.setId("intent-1");
		intent.setRequesterId("user-1");
		intent.setStatus("WAITING");
		intent.setRetryCount(0);
		intent.setPocketPayload("{\"name\":\"Failing Pocket\"}");

		when(intentMapper.update(any(), any())).thenReturn(1);
		when(businessPocketClient.createPocket(eq("user-1"), any())).thenThrow(new RuntimeException("Connection timed out"));

		boolean success = intentService.processIntent(intent, 50L);

		assertThat(success).isFalse();
		assertThat(intent.getStatus()).isEqualTo("FAILED");
		assertThat(intent.getErrorMessage()).contains("Connection timed out");
		assertThat(intent.getRetryCount()).isEqualTo(1);

		verify(intentMapper, times(1)).updateById(intent);
	}

	@Test
	@DisplayName("retryIntent loads intent by ID and attempts re-execution")
	void testRetryIntent() {
		PendingPocketIntent intent = new PendingPocketIntent();
		intent.setId("intent-failed");
		intent.setStatus("FAILED");
		intent.setRequesterId("user-1");

		when(intentMapper.selectById("intent-failed")).thenReturn(intent);
		when(intentMapper.update(any(), any())).thenReturn(1);

		BaseResponse<Map<String, Object>> response = new BaseResponse<>();
		response.setData(Map.of("id", "pocket-recovered"));
		when(businessPocketClient.createPocket(eq("user-1"), any())).thenReturn(response);

		boolean retried = intentService.retryIntent("intent-failed", 50L);

		assertThat(retried).isTrue();
		assertThat(intent.getStatus()).isEqualTo("COMPLETED");
	}
}
