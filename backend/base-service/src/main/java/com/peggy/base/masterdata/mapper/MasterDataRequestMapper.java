package com.peggy.base.masterdata.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.base.masterdata.entity.MasterDataRequest;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface MasterDataRequestMapper extends BaseMapper<MasterDataRequest> {

	/**
	 * Concurrency-safe database sequence invocation for ticket numbering.
	 */
	@Select("SELECT nextval('request_ticket_seq')")
	Long getNextTicketSeq();
}
