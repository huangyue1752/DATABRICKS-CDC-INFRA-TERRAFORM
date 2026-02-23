import json
from pyspark.sql import functions as F
# ----- Job parameters (Terraform will pass these) -----
dbutils.widgets.text("eh_namespace","")
dbutils.widgets.text("eh_name","")
dbutils.widgets.text("eh_consumer_group","")
dbutils.widgets.text("secret_scope","kv-scope")
dbutils.widgets.text("secret_key","ehns-conn-str")
dbutils.widgets.text("bronze_path","")
dbutils.widgets.text("checkpoint_path","")
dbutils.widgets.text("start_from_earliest","true") #first run:true, later: false

eh_namespace=dbutils.widgets.get("eh_namespace")
eh_name= dbutils.widgets.get("eh_name")
eh_consumer_group=dbutils.widgets.get("eh_consumer_group")
secret_scope=dbutils.widgets.get("secret_scope")
secret_key=dbutils.widgets.get("secret_key")
bronze_path=dbutils.widgets.get("bronze_path")
checkpoint_path=dbutils.widgets.get("checkpoint_path")
start_from_earliest=dbutils.widgets.get("start_from_earliest").lower()=="true"

#----- Build EH connection string from ket vault backed scope -----
# Your secret should be the Event Hubs Namespace connection string (ehns-conn-str)
# We append EntityPath (event hub name) here
eh_ns_conn=dbutils.secrets.get(scope=secret_scope,key=secret_key)

conn_str=f"{eh_ns_conn};EntityPath={eh_name}"

#adding to test
# Define the position objects as dictionaries first
starting_position = {
    "offset": "-1",          # -1 corresponds to "@earliest"
    "seqNo": -1,             # This satisfies the 'long' requirement in the error
    "enqueuedTime": None,
    "isInclusive": True
} if start_from_earliest else {
    "offset": "@latest", 
    "seqNo": -1, 
    "enqueuedTime": None, 
    "isInclusive": True
}

# Eventhubs connector expects encrypted connection string
eh_conf = {
    "eventhubs.connectionString":spark._jvm.org.apache.spark.eventhubs.EventHubsUtils.encrypt(conn_str),
    "eventhubs.consumerGroup": eh_consumer_group,
    "eventhubs.startingPosition": json.dumps(starting_position) # Pass the full JSON object
}


raw = (
    spark.readStream
        .format("eventhubs")
        .options(**eh_conf)
        .load()
)
raw.display()
