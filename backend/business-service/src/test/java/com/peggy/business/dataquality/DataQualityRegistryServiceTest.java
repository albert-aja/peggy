package com.peggy.business.dataquality;

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.dataquality.dto.DataQualityIssueDTO;
import com.peggy.business.dataquality.entity.DataQualityCheckRun;
import com.peggy.business.dataquality.entity.DataQualityIssue;
import com.peggy.business.dataquality.entity.DataQualityIssueEvent;
import com.peggy.business.dataquality.mapper.DataQualityCheckRunMapper;
import com.peggy.business.dataquality.mapper.DataQualityIssueEventMapper;
import com.peggy.business.dataquality.mapper.DataQualityIssueMapper;
import com.peggy.business.dataquality.service.impl.DataQualityRegistryServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.test.util.ReflectionTestUtils;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class DataQualityRegistryServiceTest {

	@Mock
	private DataQualityIssueMapper issueMapper;

	@Mock
	private DataQualityIssueEventMapper eventMapper;

	@Mock
	private DataQualityCheckRunMapper checkRunMapper;

	private DataQualityRegistryServiceImpl registryService;

	@BeforeEach
	void setUp() {
		MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
		TableInfoHelper.initTableInfo(assistant, DataQualityIssue.class);
		TableInfoHelper.initTableInfo(assistant, DataQualityIssueEvent.class);
		TableInfoHelper.initTableInfo(assistant, DataQualityCheckRun.class);

		registryService = new DataQualityRegistryServiceImpl(eventMapper, checkRunMapper);
		ReflectionTestUtils.setField(registryService, "baseMapper", issueMapper);

		when(issueMapper.insert((DataQualityIssue) any())).thenReturn(1);
		when(issueMapper.updateById((DataQualityIssue) any())).thenReturn(1);
	}

	@Test
	@DisplayName("Registering a new finding saves an issue with status OPEN and records DETECTED audit event")
	void testRegisterNewFinding() {
		DataQualityFindingDTO finding = DataQualityFindingDTO.builder()
				.issueCode("TX_MISSING_CATEGORY")
				.severity("LOW")
				.scopeType("USER")
				.userId(1L)
				.scopeId(10L)
				.deduplicationKey("DEDUP_TX_123")
				.title("Missing Category")
				.description("Expense has no category")
				.build();

		when(issueMapper.selectOne(any())).thenReturn(null);

		DataQualityIssue issue = registryService.registerFinding(finding);
		assertNotNull(issue);
		assertEquals("OPEN", issue.getStatus());
		assertEquals("LOW", issue.getSeverity());
		assertEquals("DEDUP_TX_123", issue.getDeduplicationKey());

		verify(issueMapper, times(1)).insert(any(DataQualityIssue.class));
		verify(eventMapper, times(1)).insert(any(DataQualityIssueEvent.class));
	}

	@Test
	@DisplayName("Acknowledging an issue transitions status to ACKNOWLEDGED and emits event")
	void testAcknowledgeIssue() {
		DataQualityIssue issue = new DataQualityIssue();
		issue.setId(500L);
		issue.setUserId(1L);
		issue.setStatus("OPEN");
		issue.setSeverity("HIGH");

		when(issueMapper.selectById(500L)).thenReturn(issue);

		DataQualityIssueDTO result = registryService.acknowledgeIssue(500L, "ADMIN", "Under investigation", 1L, true);
		assertNotNull(result);
		assertEquals("ACKNOWLEDGED", result.getStatus());
		verify(issueMapper, times(1)).updateById(any(DataQualityIssue.class));
		verify(eventMapper, times(1)).insert(any(DataQualityIssueEvent.class));
	}

	@Test
	@DisplayName("Resolving an issue transitions status to RESOLVED, sets resolvedAt, and audits action")
	void testResolveIssue() {
		DataQualityIssue issue = new DataQualityIssue();
		issue.setId(501L);
		issue.setUserId(1L);
		issue.setStatus("ACKNOWLEDGED");
		issue.setSeverity("MEDIUM");

		when(issueMapper.selectById(501L)).thenReturn(issue);

		DataQualityIssueDTO result = registryService.resolveIssue(501L, "ADMIN", "Fixed manually", 1L, true);
		assertNotNull(result);
		assertEquals("RESOLVED", result.getStatus());
		assertNotNull(result.getResolvedAt());
		verify(issueMapper, times(1)).updateById(any(DataQualityIssue.class));
	}

	@Test
	@DisplayName("Non-admin user cannot access another user's issue")
	void testSecurityBoundary() {
		DataQualityIssue issue = new DataQualityIssue();
		issue.setId(502L);
		issue.setUserId(999L); // Belongs to user 999

		when(issueMapper.selectById(502L)).thenReturn(issue);

		// User 1 attempts to access user 999's issue as non-admin
		assertThrows(BusinessException.class, () -> {
			registryService.getIssueDetail(502L, 1L, false);
		});
	}
}
