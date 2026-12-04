#!perl
use 5.20.0;
use strict;
use warnings FATAL => 'all';
use lib 't';
use Mail::TLSRPT::Pragmas;
use Test::More;
use Test::Exception;
use Mail::TLSRPT;
use Mail::TLSRPT::Report;
use Mail::TLSRPT::Policy;
use Mail::TLSRPT::Failure;

my %report_args = (
  organization_name => 'Fastmail',
  start_datetime => 1764547200,
  end_datetime => 1764633600,
  contact_info => 'tlsrpt@fastmail.example',
  report_id => '9f86d081884c7d65',
);
my %policy_args = (
  policy_type => 'sts',
  policy_string => [ 'version: STSv1', 'mode: enforce' ],
  policy_domain => 'example.net',
  policy_mx_hosts => [ 'mx.example.net' ],
  total_successful_session_count => 10,
  total_failure_session_count => 2,
);

subtest 'a failure-reason-code of 0' => sub {
  my $report = Mail::TLSRPT::Report->new( %report_args, policies => [
    Mail::TLSRPT::Policy->new( %policy_args, failures => [
      Mail::TLSRPT::Failure->new( result_type => 'validation-failure', failed_session_count => 2, failure_reason_code => '0' ),
    ]),
  ]);
  is( $report->as_json, '{"contact-info":"tlsrpt@fastmail.example",'
    . '"date-range":{"end-datetime":"2025-12-02T00:00:00Z","start-datetime":"2025-12-01T00:00:00Z"},'
    . '"organization-name":"Fastmail",'
    . '"policies":[{"failure-details":[{"failed-session-count":2,"failure-reason-code":"0","result-type":"validation-failure"}],'
    . '"policy":{"mx-host":["mx.example.net"],"policy-domain":"example.net","policy-string":["version: STSv1","mode: enforce"],"policy-type":"sts"},'
    . '"summary":{"total-failure-session-count":2,"total-successful-session-count":10}}],'
    . '"report-id":"9f86d081884c7d65"}', 'as_json keeps it' );
  like( $report->as_string, qr/^  Failure-Reason-Code: 0$/m, 'as_string keeps it' );

  my %empty = ( 'an empty string' => [ failure_reason_code => '' ], 'none' => [] );
  foreach my $name ( sort keys %empty ) {
    my $failure = Mail::TLSRPT::Failure->new( result_type => 'validation-failure', failed_session_count => 2, $empty{$name}->@* );
    is_deeply( $failure->as_struct, { 'result-type' => 'validation-failure', 'failed-session-count' => 2 }, "as_struct leaves out $name" );
    unlike( $failure->as_string, qr/Failure-Reason-Code/, "as_string leaves out $name" );
  }

  my $failure = Mail::TLSRPT::Failure->new_from_data( JSON->new->decode('{"result-type":"validation-failure","failed-session-count":2,"failure-reason-code":"0"}') );
  is( $failure->failure_reason_code, '0', 'new_from_data keeps it' );
  lives_ok( sub { $failure = Mail::TLSRPT::Failure->new_from_data( JSON->new->decode('{"result-type":"validation-failure","failed-session-count":2,"failure-reason-code":false}') ) }, 'new_from_data reads false' );
  is( $failure->failure_reason_code, undef, 'new_from_data leaves out false' );
};

done_testing;
