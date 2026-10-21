package com.peggy.base.masterdata;

import com.peggy.base.masterdata.mapper.MasterDataRequestMapper;
import com.peggy.base.masterdata.service.TicketNumberService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Collections;
import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class TicketNumberServiceTest {

	@Mock
	private MasterDataRequestMapper masterDataRequestMapper;

	private TicketNumberService ticketNumberService;

	@BeforeEach
	void setUp() {
		ticketNumberService = new TicketNumberService(masterDataRequestMapper);
	}

	@Test
	@DisplayName("Ticket code format: standard local institution with 5-digit zero-padding")
	void testGenerateTicketCode_LocalInstitution() {
		when(masterDataRequestMapper.getNextTicketSeq()).thenReturn(1L);

		String code = ticketNumberService.generateTicketCode("ID", "LOCAL", "INS");
		assertEquals("ID-INS-00001", code);
	}

	@Test
	@DisplayName("Ticket code format: global merchant scope uses GLB prefix")
	void testGenerateTicketCode_GlobalMerchant() {
		when(masterDataRequestMapper.getNextTicketSeq()).thenReturn(3L);

		String code = ticketNumberService.generateTicketCode(null, "GLB", "MRC");
		assertEquals("GLB-MRC-00003", code);
	}

	@Test
	@DisplayName("Ticket code format: numbers exceeding five digits remain valid and are not truncated")
	void testGenerateTicketCode_NumbersExceedingFiveDigits() {
		when(masterDataRequestMapper.getNextTicketSeq()).thenReturn(100042L);

		String code = ticketNumberService.generateTicketCode("ID", "LOCAL", "INS");
		assertEquals("ID-INS-100042", code);
	}

	@Test
	@DisplayName("Concurrency safety: concurrent requests do not generate duplicate ticket codes")
	void testGenerateTicketCode_ConcurrencySafety() throws Exception {
		AtomicLong sequenceMock = new AtomicLong(1);
		when(masterDataRequestMapper.getNextTicketSeq()).thenAnswer(inv -> sequenceMock.getAndIncrement());

		int threadCount = 50;
		ExecutorService executor = Executors.newFixedThreadPool(10);
		CountDownLatch startLatch = new CountDownLatch(1);
		CountDownLatch doneLatch = new CountDownLatch(threadCount);
		Set<String> generatedCodes = Collections.synchronizedSet(new HashSet<>());

		for (int i = 0; i < threadCount; i++) {
			executor.submit(() -> {
				try {
					startLatch.await();
					String code = ticketNumberService.generateTicketCode("ID", "LOCAL", "INS");
					generatedCodes.add(code);
				} catch (Exception e) {
					fail("Concurrent generation failed: " + e.getMessage());
				} finally {
					doneLatch.countDown();
				}
			});
		}

		startLatch.countDown(); // Release all threads at once
		boolean completed = doneLatch.await(5, TimeUnit.SECONDS);
		executor.shutdown();

		assertTrue(completed, "All threads should complete in time");
		assertEquals(threadCount, generatedCodes.size(), "Every generated ticket code must be unique");
	}
}
